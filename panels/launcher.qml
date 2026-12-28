// The start menu: favourites, all apps by group, emoji; one field searches apps, windows and actions, counts and converts.
import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/logic.js" as L
import "../core/emoji.js" as Emoji

Panel {
    id: root
    wide: 780; spacing: 14
    readonly property real tall: Math.min(484, bar.tall - bar.b.height - 220)
    readonly property var uses: Config.state.uses ?? {}
    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var groups: { const g = {}; apps.forEach(e => { const n = L.group(e.categories); (g[n] ?? (g[n] = [])).push(e) }); return g }
    property string side: "start"            // start, all or the name of a group
    readonly property string mode: field.text[0] === ":" ? "emoji" : field.text[0] === ">" ? "command" : ""
    readonly property string query: (mode ? field.text.slice(1) : field.text).trim()
    readonly property string page: mode === "emoji" ? "emoji" : query || mode ? "found" : side === "start" ? "start" : "grid"

    // ── What a search finds: [{ name, more, icon, glyph, run or act }] ──
    readonly property var found: {
        if (mode === "command") return query ? [{ name: query, more: "Runs it", glyph: "terminal", run: () => Wm.sh(root.query) }] : []
        if (!query || mode) return []
        const list = [], sum = L.calc(query), unit = L.convert(query)
        if (sum !== null) list.push({ name: String(sum), more: "Enter copies it", glyph: "calculate", run: () => Quickshell.clipboardText = String(sum) })
        if (unit) list.push({ name: unit, more: "Enter copies it", glyph: "straighten", run: () => Quickshell.clipboardText = unit })
        const more = e => [e.genericName, ...e.keywords, e.comment].join(" "), hits = []
        apps.forEach(e => { const s = L.score(query, e.name, more(e)); if (s) hits.push({ s: s + 4 + Math.min(15, uses[e.id] ?? 0), name: e.name, more: e.genericName || e.comment || "App", icon: e.icon, entry: e, run: () => root.start(e) }) })
        Wm.windows.forEach(w => { const s = L.score(query, w.title, w.app); if (s) hits.push({ s: s + 2, name: w.title, more: "Open window", icon: DesktopEntries.heuristicLookup(w.app)?.icon ?? w.app, run: () => Wm.activate(w) }) })
        for (const k in Acts.all) { const a = Acts.all[k], s = a.can === false ? 0 : L.score(query, a.title, k); if (s) hits.push({ s, name: a.title, more: a.sure ? "Asks first" : "Do it", glyph: a.icon, act: k }) }
        hits.sort((a, b) => b.s - a.s || a.name.localeCompare(b.name)).slice(0, 8).forEach(h => list.push(h))
        if (Companion.clever) list.push({ name: "Ask " + Companion.name + ": “" + query + "”", more: "", glyph: "motion_photos_on", stay: true, run: () => { const b = root.bar; b.show("companion", b.isles.find(i => i.name === "companion" && i.shown) ?? b.origin, "ask:" + root.query) } })
        list.push({ name: "Search the web for “" + query + "”", more: "", glyph: "travel_explore", run: () => Qt.openUrlExternally(Config.c.services.search + encodeURIComponent(root.query)) })
        return list
    }
    readonly property var recent: Config.state.emoji ?? []
    readonly property var faces: {
        if (page !== "emoji") return []
        const words = query.toLowerCase().split(/\s+/)
        if (query) return Emoji.ALL.filter(e => words.every(w => e[1].includes(w))).sort((a, b) => a[1].length - b[1].length)
        return recent.map(r => Emoji.ALL.find(e => e[0] === r)).filter(e => e).concat(Emoji.ALL.filter(e => !recent.includes(e[0])))
    }

    // ── The first page: pinned ones, then the most used. One index goes through both, so that the arrow keys can. ──
    readonly property int columns: 5
    readonly property var pins: Config.c.mod.apps.pinned.map(id => DesktopEntries.byId(id)).filter(e => e).slice(0, 15)
    readonly property var used: { const t = apps.filter(e => !pins.includes(e)).sort((a, b) => (uses[b.id] ?? 0) - (uses[a.id] ?? 0)), rows = Math.max(1, Math.floor((tall - 76) / 100) - Math.max(1, Math.ceil(pins.length / columns))); return t.slice(0, rows * columns) }
    property int at: 0
    readonly property int count: page === "start" ? pins.length + used.length : page === "found" ? found.length : page === "emoji" ? faces.length : grid.count
    onPageChanged: at = 0
    onSideChanged: at = 0
    function step(dx, dy) {
        if (page === "found") { at = Math.max(0, Math.min(count - 1, at + dy)); return dy !== 0 }
        const c = page === "emoji" ? 12 : columns, n = pins.length
        let to = at + dx + dy * c
        if (page === "start" && dy > 0 && at < n && to >= n) to = Math.floor(at / c) < Math.floor((n - 1) / c) ? n - 1 : n + at % c
        else if (page === "start" && dy < 0 && at >= n && to < n) to = n ? Math.min(n - 1, Math.floor((n - 1) / c) * c + (at - n) % c) : at
        at = Math.max(0, Math.min(count - 1, to))
        return true
    }
    function enter() {
        if (page === "found") return run(found[at])
        if (page === "emoji") return take(faces[at])
        const e = page === "start" ? pins[at] ?? used[at - pins.length] : grid.model[at]
        if (e) run({ run: () => root.start(e) })
    }

    function begin() { field.text = bar.arg; field.input.forceActiveFocus() }
    function start(e) { Config.keep("uses", Object.assign({}, uses, { [e.id]: (uses[e.id] ?? 0) + 1 })); e.execute() }
    function run(hit) { if (!hit) return; if (hit.act) return Acts.go(hit.act, bar); if (hit.stay) return hit.run(); bar.close(); hit.run() }
    function take(e) { if (!e) return; Quickshell.clipboardText = e[0]; Config.keep("emoji", [e[0]].concat(recent.filter(r => r !== e[0])).slice(0, 24)); bar.close(); Sys.say(e[0] + "  copied", "", "mood", 1800) }
    function go(to) { field.text = ""; side = to; field.input.forceActiveFocus() }
    function menu(item, x, y, e) {
        const pinned = Config.c.mod.apps.pinned, on = pinned.includes(e.id)
        popover.show(item, x, y, [{ icon: "open_in_new", text: "Open", run: () => root.run({ run: () => root.start(e) }) }]
            .concat(e.actions.slice(0, 5).map(a => ({ icon: "bolt", text: a.name, run: () => { root.bar.close(); a.execute() } })), [null,
                { icon: on ? "keep_off" : "keep", text: on ? "Take off the bar" : "Keep on the bar", run: () => Config.set("mod.apps.pinned", on ? pinned.filter(p => p !== e.id) : pinned.concat(e.id)) },
                { icon: "content_copy", text: "Copy its name", run: () => Quickshell.clipboardText = e.id }], uses[e.id] ? [{ icon: "history_toggle_off", text: "Forget how often I use it", run: () => { const u = Object.assign({}, root.uses); delete u[e.id]; Config.keep("uses", u) } }] : []))
    }

    component Side: Rectangle {
        id: tab
        property string icon
        property string text
        property string n: ""
        property bool on: false
        signal clicked()
        width: 172; height: 34; radius: 11; color: on ? Theme.track : "transparent"
        Icon { x: 11; size: 18; name: tab.icon; fill: tab.on ? 1 : 0; color: tab.on ? Theme.accent : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        Txt { x: 40; height: parent.height; width: parent.width - 74; text: tab.text; color: tab.on ? Theme.text : Theme.dim }
        Txt { anchors { right: parent.right; rightMargin: 11 } height: parent.height; text: tab.n; size: 11.5; soft: true; color: Theme.faint }
        Tap { label: tab.text; activeFocusOnTab: true; Keys.onReturnPressed: tab.clicked(); onClicked: tab.clicked() }
    }

    Field {
        id: field
        width: root.inner; implicitHeight: 52; radius: Math.min(17, Theme.k.panelRadius); size: 16; icon: root.mode === "emoji" ? "mood" : root.mode === "command" ? "terminal" : "search"; hint: "Search apps, windows and actions, or count"
        onEdited: root.at = 0
        onAccepted: root.enter()
        Keys.onPressed: e => { const s = { [Qt.Key_Down]: [0, 1], [Qt.Key_Up]: [0, -1], [Qt.Key_Right]: [1, 0], [Qt.Key_Left]: [-1, 0] }[e.key]; if (s && root.step(s[0], s[1])) e.accepted = true }
        Btn { visible: !!field.text; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } icon: "close"; label: "Clear"; onClicked: root.go(root.side) }
    }
    Item {
        width: root.inner; height: root.tall
        // ── The side ──
        Column {
            id: sides
            width: 172; spacing: 2
            Side { icon: "star"; text: "Favourites"; on: root.page === "start"; onClicked: root.go("start") }
            Side { icon: "apps"; text: "All apps"; n: root.apps.length; on: root.page === "grid" && root.side === "all"; onClicked: root.go("all") }
            Repeater { model: L.GROUPS.filter(g => root.groups[g[0]]); Side { required property var modelData; icon: modelData[1]; text: modelData[0]; n: root.groups[modelData[0]].length; on: root.page === "grid" && root.side === modelData[0]; onClicked: root.go(modelData[0]) } }
        }
        Rectangle { x: 185; width: 1; height: parent.height; color: Qt.alpha(Theme.text, 0.07) }

        // ── Favourites ──
        Item {
            visible: root.page === "start"
            x: 200; width: parent.width - x; height: parent.height
            readonly property real one: width / root.columns
            readonly property real second: (root.pins.length ? 30 + Math.ceil(root.pins.length / root.columns) * 98 + 10 : 0)
            Txt { visible: root.pins.length > 0; x: 6; height: 26; text: "Pinned" }
            Txt { visible: root.pins.length > 0; anchors { right: parent.right; rightMargin: 6 } height: 26; text: "Right-click an app to pin it"; soft: true; size: 12 }
            Txt { x: 6; y: parent.second; height: 26; text: "Used most" }
            Repeater {
                model: root.pins.concat(root.used)
                AppCell {
                    required property var modelData
                    required property int index
                    readonly property int n: index - root.pins.length
                    entry: modelData; on: root.at === index
                    width: parent.one; height: 98
                    x: ((n < 0 ? index : n) % root.columns) * width; y: 28 + (n < 0 ? 0 : parent.second) + Math.floor((n < 0 ? index : n) / root.columns) * 98
                    onPointed: root.at = index; onPicked: root.run({ run: () => root.start(modelData) }); onMenu: (x, y) => root.menu(this, x, y, modelData)
                }
            }
        }
        // ── All, or one group ──
        GridView {
            id: grid
            visible: root.page === "grid"
            x: 200; width: parent.width - x; height: parent.height; clip: true
            cellWidth: Math.floor(width / root.columns); cellHeight: 98
            boundsBehavior: Flickable.StopAtBounds
            model: root.side === "all" ? root.apps : root.groups[root.side] ?? []
            currentIndex: root.at; highlightMoveDuration: 0
            delegate: AppCell { required property var modelData; required property int index; entry: modelData; on: root.at === index; width: grid.cellWidth; height: 98; onPointed: root.at = index; onPicked: root.run({ run: () => root.start(modelData) }); onMenu: (x, y) => root.menu(this, x, y, modelData) }
        }
        // ── Emoji ──
        GridView {
            id: smiles
            visible: root.page === "emoji"
            x: 200; width: parent.width - x; height: parent.height; clip: true
            cellWidth: Math.floor(width / 12); cellHeight: 46
            boundsBehavior: Flickable.StopAtBounds
            model: root.faces
            currentIndex: root.at; highlightMoveDuration: 0
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: smiles.cellWidth; height: 46; radius: 12; color: root.at === index ? Theme.track : "transparent"
                Text { anchors.centerIn: parent; text: modelData[0] ?? ""; font { pixelSize: 25; family: "Noto Color Emoji" } }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; Accessible.role: Accessible.Button; Accessible.name: modelData[1] ?? ""; onPositionChanged: root.at = index; onClicked: root.take(modelData) }
            }
            Txt { visible: !smiles.count; anchors.centerIn: parent; soft: true; text: "None with that name" }
        }
        // ── Found ──
        ListView {
            id: list
            visible: root.page === "found"
            x: 200; width: parent.width - x; height: parent.height; clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.found
            currentIndex: root.at; highlightMoveDuration: 0
            delegate: Item {
                id: hit
                required property var modelData
                required property int index
                readonly property bool on: root.at === index
                width: list.width; height: index ? 54 : 74
                Rectangle { anchors { fill: parent; margins: 1 } radius: 15; color: hit.on ? Theme.track : hit.index ? "transparent" : Theme.card }
                AppIcon { visible: !hit.modelData.glyph; x: 12; size: hit.index ? 34 : 46; icon: hit.modelData.icon ?? ""; name: hit.modelData.name; anchors.verticalCenter: parent.verticalCenter }
                Glyph { visible: !!hit.modelData.glyph; x: 13; badge: "soft"; size: hit.index ? 24 : 36; name: hit.modelData.glyph ?? ""; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    x: hit.index ? 60 : 72; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                    Txt { text: hit.modelData.name; size: hit.index ? 14 : 17; width: Math.min(implicitWidth, list.width - 130) }
                    Txt { visible: !!text; text: hit.modelData.more ?? ""; soft: true; size: 12; width: Math.min(implicitWidth, list.width - 130) }
                }
                Icon { visible: hit.on; name: "keyboard_return"; size: 17; color: Theme.dim; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; Accessible.role: Accessible.Button; Accessible.name: hit.modelData.name; onPositionChanged: root.at = hit.index; onClicked: m => m.button === Qt.LeftButton ? root.run(hit.modelData) : hit.modelData.entry ? root.menu(this, m.x, m.y, hit.modelData.entry) : null }
            }
            Txt { visible: !list.count; anchors.centerIn: parent; soft: true; text: "Type a command; Enter runs it" }
        }
    }
    // ── The foot ──
    Item {
        width: root.inner; height: 38
        Rectangle { y: -7; width: parent.width; height: 1; color: Qt.alpha(Theme.text, 0.07) }
        Row {
            y: 2; height: 36; spacing: 10
            Face { width: 34; height: 34; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: Sys.fullName || Sys.user; width: Math.min(implicitWidth, 150); anchors.verticalCenter: parent.verticalCenter }
        }
        Row {
            x: 200; y: 4; spacing: 6
            Btn { icon: "mood"; text: "Emoji"; flat: root.mode !== "emoji"; on: root.mode === "emoji"; onClicked: { field.text = ":"; root.at = 0; field.input.forceActiveFocus() } }
            Btn { icon: "terminal"; text: "Command"; flat: root.mode !== "command"; on: root.mode === "command"; onClicked: { field.text = ">"; field.input.forceActiveFocus() } }
            Btn { visible: Config.c.services.clipboard && Acts.linux; icon: "content_paste"; label: "Clipboard"; onClicked: root.bar.show("clipboard", root.bar.origin) }
            Btn { icon: "settings"; label: "Settings"; onClicked: root.bar.show("settings", root.bar.origin) }
        }
        PowerRow { bar: root.bar; anchors.right: parent.right; y: 4 }
    }
    Popover { id: popover; parent: root }
}
