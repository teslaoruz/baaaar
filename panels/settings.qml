// Built from OPTIONS in core/logic.js: a new option there is a new line here.
import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 820; middle: true
    readonly property var pages: [["Presets", "auto_awesome"], ["Style", "texture"], ["Colour", "palette"], ["Layout", "view_week"], ["Size", "straighten"], ["Motion", "animation"], ["System", "tune"]]
    property string page: L.MODULES[bar.arg] || bar.arg.startsWith("custom:") ? "Layout" : pages.some(p => p[0] === bar.arg) ? bar.arg : "Presets"
    function begin() { seek.input.forceActiveFocus() }      // typing searches
    property string chosen: L.MODULES[bar.arg] || bar.arg.startsWith("custom:") ? bar.arg : ""          // the module whose options are shown
    property string sought: ""
    onPageChanged: view.contentY = 0
    /// The options of the chosen thing are below the arrangement: go there.
    onChosenChanged: if (chosen) reach.restart()
    Component.onCompleted: if (chosen) reach.restart()
    Timer { id: reach; interval: 60; onTriggered: { glide.to = Math.max(0, Math.min(view.contentHeight - view.height, heading.y - 6)); glide.restart() } }
    NumberAnimation { id: glide; target: view; property: "contentY"; duration: Config.c.motion.on ? 320 : 0; easing.type: Easing.OutCubic }
    readonly property var c: Config.c
    readonly property var mine: Config.state.looks ?? ({})
    /// Everything that makes the bar look as it does now, but not which screens it is on.
    function snapshot() { const b = Object.assign({}, c.bar); delete b.screens; return { bar: b, look: c.look, motion: c.motion, colors: c.colors, mod: { apps: { size: c.mod.apps.size } } } }
    function named(o) { return o.m ? L.MODULES[o.m] + ": " + o.l.toLowerCase() : o.l }

    component Choice: Item {
        id: choice
        required property var modelData
        readonly property var value: L.get(root.c, modelData.k)
        readonly property bool stacked: (modelData.o ?? []).length > 5 || !!modelData.many
        visible: !modelData.when || L.get(root.c, modelData.when[0]) === modelData.when[1]
        width: parent?.width ?? 0
        height: visible ? Math.max(46, field.y + field.height + (stacked ? 12 : 8)) : 0
        Rectangle { visible: choice.y > 0; width: parent.width; height: 1; color: Qt.alpha(Theme.text, 0.05) }
        Txt { x: 4; height: 46; width: choice.stacked ? parent.width : 226; text: root.sought ? root.named(choice.modelData) : choice.modelData.l; font.weight: 500; wrapMode: Text.WordWrap; maximumLineCount: 2 }
        Loader {
            id: field
            x: choice.stacked ? 4 : 238; width: parent.width - x - 4
            y: choice.stacked ? 40 : Math.max(8, (46 - height) / 2)
            sourceComponent: choice.modelData.many ? several : choice.modelData.o ? chips : choice.modelData.r ? slider : choice.modelData.c ? colour : choice.modelData.t !== undefined ? words : toggle
        }
        Component { id: chips; Chips { options: choice.modelData.o; value: choice.value; onChosen: v => Config.set(choice.modelData.k, v) } }
        Component { id: several; Flow {
            spacing: 6
            Repeater {
                model: choice.modelData.many
                Btn { required property string modelData; readonly property var act: Acts.all[modelData]; implicitHeight: 30; icon: act.icon; iconSize: 16; text: act.title; on: choice.value.includes(modelData); onClicked: Config.set(choice.modelData.k, on ? choice.value.filter(v => v !== modelData) : choice.value.concat(modelData)) }
            }
        } }
        Component { id: toggle; Item { height: 24; Toggle { anchors.right: parent.right; label: choice.modelData.l; on: !!choice.value; onClicked: Config.set(choice.modelData.k, !choice.value) } } }
        Component { id: words; Field {
            hint: choice.modelData.t; text: choice.value ?? ""
            onAccepted: t => Config.set(choice.modelData.k, t)
            input.onActiveFocusChanged: if (!input.activeFocus && text !== (choice.value ?? "")) Config.set(choice.modelData.k, text)
        } }
        Component { id: colour; Swatches { value: choice.value; onChosen: v => Config.set(choice.modelData.k, v) } }
        Component { id: slider; Item {
            height: 24
            Slide { width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; label: choice.modelData.l; from: choice.modelData.r[0]; to: choice.modelData.r[1]; step: choice.modelData.r[2]; value: choice.value; onMoved: v => Config.set(choice.modelData.k, +v.toFixed(3)) }
            Txt { anchors { right: parent.right; verticalCenter: parent.verticalCenter } soft: true; text: +choice.value.toFixed(2) }
        } }
    }
    component Swatches: Row {
        id: swatches
        property string value
        property bool none: false        // may be left to the theme
        signal chosen(string v)
        spacing: 5
        Repeater {
            model: (swatches.none ? [""] : []).concat(["#f87171", "#fb923c", "#fbbf24", "#4ade80", "#2dd4bf", "#60a5fa", "#a78bfa", "#f472b6"])
            Rectangle {
                required property string modelData
                width: 22; height: 22; radius: 11; anchors.verticalCenter: parent.verticalCenter
                color: modelData || Theme.accent
                border { width: swatches.value === modelData ? 3 : 0; color: Theme.text }
                Icon { visible: !parent.modelData; anchors.centerIn: parent; size: 14; name: "format_color_reset"; color: Theme.on(Theme.accent) }
                Tap { label: parent.modelData || "As the theme says"; onClicked: swatches.chosen(parent.modelData) }
            }
        }
        Field { width: 80; implicitHeight: 30; hint: "#rrggbb"; text: swatches.value; onAccepted: t => { if (/^#[0-9a-f]{6}$/i.test(t.trim())) swatches.chosen(t.trim()) } }
    }
    component Group: Card {
        default property alias rows: inside.data
        width: options.width; height: inside.height + 16
        clip: true
        Column { id: inside; x: 12; y: 7; width: parent.width - 24 }
    }
    /// A small drawing of the bar a look makes.
    component Tiny: Item {
        id: tiny
        property var l
        readonly property bool strip: l.bar.join === "bar"
        readonly property bool caps: !!l.bar.capsules && strip
        readonly property real r: Math.min(10, l.look.radius * 0.5)
        readonly property var w: ({ a: 24, b: 40, c: 62, d: 46, e: 26 })
        readonly property var xs: L.place([["a", "b"], ["c"], ["d", "e"]], w, width, l.bar.join === "groups" ? 0 : 5, strip ? 7 : 0, l.bar.align === "centred" ? "packed" : l.bar.align)
        height: 26
        Rectangle { visible: tiny.strip; x: l.bar.align === "spread" ? 0 : tiny.xs.a - 6; width: l.bar.align === "spread" ? parent.width : tiny.xs.e + 26 + 6 - x; height: 26; radius: tiny.r; color: Qt.alpha(Theme.text, 0.1); border { width: l.look.border ? 1 : 0; color: Theme.track } }
        Repeater {
            model: ["a", "b", "c", "d", "e"]
            Rectangle {
                id: part
                required property string modelData
                readonly property color hue: tiny.l.look.colour === "family" ? ({ a: Theme.accent, b: Theme.family.machine, c: Theme.accent, d: Theme.family.link, e: Theme.family.sound })[modelData] ?? Theme.accent : ["mono", "duo"].includes(tiny.l.look.colour) ? (modelData === "a" && tiny.l.look.colour === "duo" ? Theme.accent : Theme.text) : Theme.accent
                x: tiny.xs[modelData]; width: tiny.w[modelData]; anchors.verticalCenter: parent.verticalCenter
                height: tiny.caps ? 18 : 24; radius: Math.min(tiny.r, height / 2)
                color: tiny.l.look.fill === "outline" || tiny.l.look.fill === "none" || (tiny.strip && !tiny.caps) ? "transparent" : Theme.track
                border { width: tiny.l.look.fill === "outline" ? 1.5 : 0; color: Theme.accent }
                Rectangle { x: 7; width: 9; height: 9; radius: tiny.l.look.badge === "solid" ? 3 : 4.5; color: tiny.l.look.badge === "soft" ? Qt.alpha(part.hue, 0.5) : part.hue; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { visible: part.width > 30; x: 20; width: parent.width - 28; height: 4; radius: 2; color: Qt.alpha(Theme.text, 0.45); anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    component Preset: Card {
        id: card
        property string name
        property string about
        property var l
        property bool own: false
        readonly property bool on: JSON.stringify(L.merge(root.c, l)) === JSON.stringify(root.c)
        width: (options.width - 10) / 2; height: 122
        border { width: on ? 1.5 : 0; color: on ? Theme.accent : "transparent" }
        Tiny { x: 16; y: 20; width: parent.width - 32; l: card.l }
        Txt { x: 16; y: 68; text: card.name; size: 15; width: parent.width - 60 }
        Txt { x: 16; y: 90; soft: true; size: 12.5; text: card.about }
        Tap { label: card.name; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: Config.apply(card.l) }
        Btn { visible: card.own; anchors { right: parent.right; bottom: parent.bottom; margins: 8 } icon: "delete"; iconSize: 17; label: "Delete this look"; onClicked: { const l = Object.assign({}, root.mine); delete l[card.name]; Config.keep("looks", l) } }
        Icon { visible: card.on && !card.own; anchors { right: parent.right; rightMargin: 14 } y: 68; name: "check"; size: 19; color: Theme.accent }
    }

    Item {
        width: root.inner; height: 580
        // ── Pages ──
        Column {
            width: 164; spacing: 3
            Row {
                spacing: 2; leftPadding: 6
                Image { width: 28; height: 28; source: "file://" + Quickshell.shellPath("assets/sheep.svg"); sourceSize: Qt.size(56, 56) }
                Txt { height: 34; text: "Settings"; size: 19; leftPadding: 8 }
            }
            Field { id: seek; width: 164; implicitHeight: 34; icon: "search"; hint: "Search"; onEdited: t => { root.sought = t.trim().toLowerCase(); view.contentY = 0 } }
            Item { width: 1; height: 5 }
            Repeater {
                model: root.pages
                Rectangle {
                    id: tab
                    required property var modelData
                    readonly property bool on: root.page === modelData[0] && !root.sought
                    width: 164; height: 38; radius: 12; color: on ? Theme.track : "transparent"
                    Icon { x: 11; size: 19; name: tab.modelData[1]; fill: tab.on ? 1 : 0; color: tab.on ? Theme.accent : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: 42; height: parent.height; text: tab.modelData[0]; color: tab.on ? Theme.text : Theme.dim }
                    Tap { label: tab.modelData[0]; activeFocusOnTab: true; Keys.onReturnPressed: clicked(null); onClicked: { root.sought = ""; root.page = tab.modelData[0] } }
                }
            }
        }
        Btn { anchors.bottom: parent.bottom; icon: "edit_note"; text: "Edit the file"; onClicked: { Config.set("look.theme", root.c.look.theme); Qt.openUrlExternally("file://" + Config.dir + "/config.json"); root.bar.close() } }

        Flickable {
            id: view
            x: 184; width: parent.width - x; height: parent.height
            contentHeight: options.height; clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: options
                width: view.width - 8; spacing: 10

                // ── Searching ──
                Group {
                    visible: !!root.sought
                    Repeater { model: root.sought ? L.OPTIONS.filter(o => (root.named(o) + " " + (o.p ?? "") + " " + (o.o ?? []).join(" ")).toLowerCase().includes(root.sought)).slice(0, 40) : []; Choice {} }
                    Txt { visible: !parent.children.some(i => i.modelData); height: 46; text: "No setting with that name"; soft: true }
                }

                // ── Whole looks ──
                Txt { visible: root.page === "Presets" && !root.sought; height: 30; text: "Start from one of these, then change anything"; soft: true }
                Grid {
                    visible: root.page === "Presets" && !root.sought
                    columns: 2; spacing: 10
                    Repeater { model: Object.keys(L.LOOKS); Preset { required property string modelData; name: modelData; about: L.ABOUT[modelData]; l: L.LOOKS[modelData] } }
                    Repeater { model: Object.keys(root.mine); Preset { required property string modelData; name: modelData; about: "Yours, with its order and colours"; l: root.mine[modelData]; own: true } }
                }
                Group {
                    visible: root.page === "Presets" && !root.sought
                    Item {
                        width: parent.width; height: 48
                        Txt { x: 4; height: 48; text: "Keep the bar as it is now"; font.weight: 500 }
                        Field { id: called; anchors { right: keep.left; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 180; hint: "A name for it"; onAccepted: keep.clicked() }
                        Btn { id: keep; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } icon: "bookmark_add"; text: "Save"; on: true; opacity: called.text.trim() ? 1 : 0.5; onClicked: { const n = called.text.trim(); if (n) { Config.keep("looks", Object.assign({}, root.mine, { [n]: root.snapshot() })); called.text = "" } } }
                    }
                }

                // ── Order and arrangement ──
                Arrange { visible: root.page === "Layout" && !root.sought; width: parent.width; chosen: root.chosen; onPicked: n => root.chosen = root.chosen === n ? "" : n }
                Row {
                    id: heading
                    visible: root.page === "Layout" && !!root.chosen && !root.sought
                    height: 34; spacing: 10; leftPadding: 4
                    Glyph { badge: "soft"; name: L.ICONS[root.chosen] ?? "extension"; size: 20; ink: Theme.tone(root.chosen); anchors.verticalCenter: parent.verticalCenter }
                    Txt { height: 34; text: L.MODULES[root.chosen] ?? root.chosen.replace("custom:", ""); size: 16 }
                }
                Group {
                    visible: root.page === "Layout" && !!root.chosen && !root.sought
                    Item {
                        width: parent.width; height: 46
                        Txt { x: 4; height: 46; text: "Colour"; font.weight: 500 }
                        Swatches { x: 238; height: 46; none: true; value: root.c.colors[root.chosen] ?? ""; onChosen: v => Config.set("colors", Object.assign({}, root.c.colors, { [root.chosen]: v })) }
                    }
                    Repeater { model: root.page === "Layout" ? L.OPTIONS.filter(o => o.m && o.m === root.chosen) : []; Choice {} }
                    Repeater { model: root.page === "Layout" && root.chosen ? L.GESTURES.map(g => ({ k: "on." + root.chosen + "." + g[0], l: g[1], t: "A command, panel:system or do:night" })) : []; Choice {} }
                }
                Group {
                    visible: !root.sought && root.page !== "Presets"
                    Repeater { model: L.OPTIONS.filter(o => o.p === root.page); Choice {} }
                }
            }
        }
        Rectangle { visible: view.contentHeight > view.height; anchors { right: parent.right; rightMargin: -8 } width: 4; radius: 2; color: Theme.track; y: view.visibleArea.yPosition * view.height; height: view.visibleArea.heightRatio * view.height }
    }
}
