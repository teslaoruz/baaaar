// The bar of one screen, and the panel that grows out of it. The panel has a window of its own: if this one changed its size,
// the compositor would move the bar along with it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui
import "core/logic.js" as L

PanelWindow {
    id: win
    required property var modelData
    readonly property var b: Config.c.bar
    readonly property real s: b.scale
    readonly property bool bottom: b.edge !== "top"
    readonly property real wide: width / s
    readonly property real tall: modelData.height / s
    // Lists compared by what is in them, so that a change of colour does not rebuild the bar.
    readonly property string zoneKey: JSON.stringify([b.left, b.center, b.right])
    readonly property var zones: {
        const seen = {}
        return JSON.parse(zoneKey).map(z => z.filter(n => !seen[n] && (seen[n] = L.MODULES[n] || Config.c.custom[n.replace("custom:", "")])))
    }
    readonly property var isles: { const a = []; for (let i = 0; i < islands.count; i++) if (islands.itemAt(i)) a.push(islands.itemAt(i)); return a }
    readonly property var wants: { const w = {}; isles.forEach(i => w[i.name] = i.want); return w }
    readonly property var xs: L.hold(L.place(zones, wants, wide - b.ends * 2, b.gap, edgeRoom, b.align, b.part), wants, zones, b.align, held, wide - b.ends * 2)
    /// { name, x }: the island the pointer is on. It stays where it is until the pointer has left the bar, whatever comes or goes beside it.
    property var held: null
    onBChanged: held = null
    Timer { running: !!win.held && !over.hovered && !win.open; interval: 500; onTriggered: win.held = null }
    /// The nearest part beside `name` that something can sit on.
    function perch(name) {
        const z = zones.find(z => z.includes(name)) ?? [], at = z.indexOf(name)
        const near = z.slice(0, at).reverse().concat(z.slice(at + 1)).map(n => isles.find(i => i.name === n))
        return near.find(i => i && i.shown && !i.mod.rides && !/^(spacer|divider)/.test(i.name)) ?? null
    }
    /// How far something sticks out over the bar between these two places, for what floats over it.
    function reachOver(x, width) { return Math.max(0, ...isles.filter(i => i.visible && i.reach && i.x < x + width && i.x + i.width > x).map(i => i.reach)) }
    readonly property real edgeRoom: b.margin + (b.capsules && b.join === "bar" ? 5 : 0)
    /// What is left between the islands; asked when one wants to unfold.
    function spare() { return room - (wants.apps ?? 0) }
    /// The room the apps may take.
    readonly property real room: wide - b.ends * 2 - edgeRoom * 2 - Math.max(0, b.part - b.gap) * 2 - isles.reduce((a, i) => a + (i.name !== "apps" && i.want ? i.want + b.gap : 0), 0)

    // ── What is tucked behind the arrow ──
    property bool unfolded: false
    onUnfoldedChanged: Sys.watchers += unfolded ? 1 : -1
    readonly property bool folds: zones.some(z => z.includes("more"))
    Timer { running: win.unfolded && !win.open && !over.hovered; interval: 5000; onTriggered: win.unfolded = false }

    // ── The open panel ──
    property string panel: ""
    property var origin: null
    property string arg: ""
    property var menu: null           // the tray menu that is shown: { menu, title, sub, icon }
    readonly property bool open: panel !== ""
    function toggle(name, from, what) { panel === name && origin === from && arg === (what ?? "") ? close() : show(name, from, what) }
    function show(name, from, what) {
        hint(null)
        Tools.screen = modelData.name
        if (!open && shine.value < 0.05 && from) { px.put(from.x); pw.put(from.width); ph.put(b.height); pe.put(b.margin) }
        origin = from; arg = what ?? ""; panel = name
        above.item.load(Quickshell.shellPath("panels/" + name + ".qml"))
    }
    function close() { if (open) { panel = ""; linger.restart() } }

    // ── The words next to what the pointer is on ──
    property var hinted: null
    property string hintText: ""
    property real hintX: 0
    function hint(item, text) {
        const soon = hinting || warm.running      // from one thing to the next the words follow at once
        if (!item || !text || open) { if (hinting) warm.restart(); hinted = null; return hintWait.stop() }
        hinted = item; hintText = text; hintX = item.mapToItem(stage, item.width / 2, 0).x
        soon ? hintWait.stop() : hintWait.restart()
    }
    /// The pointer has left it. The next thing may have spoken already.
    function unhint(item) { if (hinted === item) hint(null) }
    Timer { id: warm; interval: 300 }
    Timer { id: hintWait; interval: 380 }
    readonly property bool hinting: hinted && hintText && !open && !hintWait.running

    screen: modelData
    color: "transparent"
    anchors { left: true; right: true; bottom: win.bottom; top: !win.bottom }
    implicitHeight: Math.ceil((b.height + b.margin + 68) * s)      // with room for the words and messages over it
    exclusiveZone: b.hide === "auto" ? 0 : Math.round((b.height + b.margin) * s)
    WlrLayershell.namespace: "baaaar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    /// Something is being dragged out of the panel: everything beside it has to be reachable for the drop.
    property bool handing: false
    mask: open && !handing ? null : clicks
    component Spot: Region { property Item of; property bool on: true; x: Math.round(of.x * win.s); y: Math.round(of.y * win.s); width: on ? Math.round(of.width * win.s) : 0; height: Math.round(of.height * win.s) }
    Spot { id: news; of: pop; on: pop.on && pop.now === "toast" }
    Region { id: clicks; regions: places.instances.concat(news); x: 0; y: win.b.hide === "auto" && win.bottom ? win.height - 3 : 0; width: win.b.hide === "auto" ? win.width : 0; height: 3 }
    Variants { id: places; model: win.isles; Region { required property var modelData; x: Math.round(modelData.x * win.s); y: Math.round((line.y + modelData.y) * win.s); width: modelData.visible ? Math.round(modelData.width * win.s) : 0; height: Math.round(modelData.height * win.s) } }

    BackgroundEffect.blurRegion: Theme.k.blur ? glassy : null
    Region { id: glassy; regions: plates.instances }
    Variants {
        id: plates
        model: (win.b.join === "islands" ? win.isles : win.b.join === "groups" ? [zone0, zone1, zone2] : [whole])
        Region {
            required property var modelData
            readonly property bool seen: modelData.visible && modelData.opacity > 0.4 && Theme.blur
            x: Math.round(modelData.x * win.s); y: Math.round((modelData.y + (modelData.lead ?? 0) + line.y) * win.s)
            width: seen ? Math.round(modelData.width * win.s) : 0; height: Math.round((modelData.height - (modelData.reach ?? 0)) * win.s)
            radius: Math.round((modelData.radius ?? modelData.glass.radius) * win.s)
        }
    }

    LazyLoader { active: Sys.awake; IdleInhibitor { window: win; enabled: true } }

    // ── Hiding ──
    readonly property bool away: b.hide === "auto" && !open && !over.hovered && !linger.running && !nudging
    Timer { id: linger; interval: 600 }
    Spring { id: slide; to: win.away ? win.b.height + win.b.margin + 12 : 0; omega: 20; zeta: 0.85 }

    Item {
        id: stage
        width: win.wide; height: win.height / win.s
        scale: win.s; transformOrigin: Item.TopLeft
        HoverHandler { id: over; onHoveredChanged: if (!hovered) linger.restart() }
        MouseArea { anchors.fill: parent; enabled: win.open && !win.handing; onClicked: win.close() }

        component Zone: Glass {
            property var mine: []
            readonly property var ends: mine.filter(i => i.visible)
            visible: ends.length > 0
            x: ends.length ? Math.min(...ends.map(i => i.x)) : 0
            width: ends.length ? Math.max(...ends.map(i => i.x + i.width)) - x : 0
            height: win.b.height
        }
        Item {
            id: line
            y: win.bottom ? stage.height - win.b.margin - win.b.height + slide.value : win.b.margin - slide.value
            width: parent.width; height: win.b.height
            Zone { id: zone0; mine: win.b.join === "groups" ? win.isles.filter(i => win.zones[0].includes(i.name)) : [] }
            Zone { id: zone1; mine: win.b.join === "groups" ? win.isles.filter(i => win.zones[1].includes(i.name)) : [] }
            Zone { id: zone2; mine: win.b.join === "groups" ? win.isles.filter(i => win.zones[2].includes(i.name)) : [] }
            Glass {
                id: whole
                readonly property bool hug: win.b.align !== "spread"
                readonly property var ends: win.b.join === "bar" ? win.isles.filter(i => i.visible) : []
                visible: win.b.join === "bar"
                x: hug && ends.length ? Math.min(...ends.map(i => i.x)) - 6 : win.b.margin + win.b.ends
                width: hug && ends.length ? Math.max(...ends.map(i => i.x + i.width)) + 6 - x : parent.width - x * 2
                height: win.b.height
            }
            Repeater { id: islands; model: ScriptModel { values: [].concat(...win.zones) } Island { bar: win } }
        }

        // Mesa keeps freed graphics buffers until the next one is freed, and a bar at rest frees none: a panel would leave 80 MB behind.
        // So a picture nobody sees comes and goes once.
        Item { id: purge; visible: false; x: -2000; width: 512; height: 512; layer.enabled: true; Rectangle { width: 1; height: 1 } }

        Pop { id: pop; bar: win; here: !win.open; y: win.bottom ? Math.min(line.y, stage.height - win.b.margin) - height - 8 : Math.max(line.y + line.height, win.b.margin) + 8 }

        Glass {
            id: tip
            visible: win.hinting && !pop.on
            fill: Theme.panel; radius: 9
            width: Math.min(words.implicitWidth, 420) + 20; height: 28
            x: Math.min(win.wide - width - 6, Math.max(6, win.hintX - width / 2))
            readonly property real off: 7 + win.reachOver(x, width)
            y: win.bottom ? line.y - height - off : line.y + line.height + off
            Txt { id: words; anchors.centerIn: parent; width: parent.width - 20; text: win.hintText; size: 12.5; horizontalAlignment: Text.AlignHCenter }
        }
    }

    // ── What lies over the screen: the open panel, and what the companion says. Only there while it is needed ──
    readonly property bool nudging: !!Companion.note && !open && isles.some(i => i.name === "companion" && i.shown)
    onNudgingChanged: if (!nudging) fading.restart()
    Timer { id: fading; interval: 250 }
    readonly property var body: above.item?.body.item ?? null
    Spring { id: px; omega: 22; to: win.open ? Math.min(win.wide - pw.to - 8, Math.max(8, win.body?.middle ? (win.wide - pw.to) / 2 : (win.origin ? win.origin.x + win.origin.width / 2 : win.wide / 2) - pw.to / 2)) : win.origin?.x ?? value }
    Spring { id: pw; omega: 22; to: win.open ? win.body?.implicitWidth ?? 300 : win.origin?.width ?? value }
    Spring { id: ph; omega: 22; to: win.open ? Math.min(win.tall - win.b.height - win.b.margin - 30, win.body?.implicitHeight ?? 200) : win.b.height }
    Spring { id: pe; omega: 22; to: win.open ? win.b.margin + win.b.height + 9 : win.b.margin }
    Spring { id: shine; to: win.open ? 1 : 0; omega: win.open ? 34 : 22; zeta: 1; eps: 0.01; onValueChanged: if (value === 0 && !win.open) { if (above.item) above.item.body.source = ""; tidy.restart() } }
    Timer { id: tidy; interval: 1500; onTriggered: { gc(); purge.visible = true } }      // what a panel used goes back now, not when more is needed
    Timer { running: purge.visible; interval: 100; onTriggered: purge.visible = false }

    // On Windows the first window of this kind takes seconds to come, so it comes once while nobody waits for it.
    Timer { id: warming; interval: 500 }
    Timer { running: Wm.desktop === "Windows"; interval: 1500; onTriggered: warming.start() }
    LazyLoader {
        id: above
        active: win.open || warming.running || shine.value > 0 || win.nudging || fading.running
        PanelWindow {
            id: top
            property alias body: body
            function load(file) {
                body.setSource(file, { bar: win })
                if (Config.c.motion.on) { appear.put(0); appear.go() }
                sheet.forceActiveFocus()
                body.item?.begin?.()
            }
            screen: win.modelData
            color: "transparent"
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "baaaar-panel"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: win.handing || !win.open ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            // A click beside the panel closes it, but the bar itself can still be used.
            mask: win.handing ? only : win.open ? wholly : foot
            Spot { id: only; of: glass }
            Spot { id: foot; of: nudge; on: nudge.on }
            Region { id: wholly; width: top.width; height: top.height; Region { intersection: Intersection.Subtract; y: win.bottom ? top.height - height : 0; width: top.width; height: Math.round((win.b.height + win.b.margin) * win.s) } }
            BackgroundEffect.blurRegion: Theme.k.blur ? pane : null
            Region { id: pane; x: Math.round(glass.x * win.s); y: Math.round(glass.y * win.s); width: glass.opacity > 0.4 ? Math.round(glass.width * win.s) : 0; height: Math.round(glass.height * win.s); radius: Math.round(glass.radius * win.s) }

            Item {
                id: sheet
                width: win.wide; height: top.height / win.s
                scale: win.s; transformOrigin: Item.TopLeft
                Keys.onEscapePressed: win.close()
                MouseArea { anchors.fill: parent; enabled: win.open && !win.handing; onClicked: win.close() }
                Nudge { id: nudge; bar: win; readonly property real off: win.b.margin + win.b.height + 8 + (by?.reach ?? 0) + (pop.on ? pop.height + 8 : 0); y: win.bottom ? sheet.height - off - height : off }
                // Over the bar there is a panel now, so messages come at the other edge of the screen.
                Pop { bar: win; here: win.open; y: win.bottom ? 24 : sheet.height - height - 24 }
                Glass {
                    id: glass
                    visible: opacity > 0
                    opacity: Math.min(1, shine.value)
                    fill: Theme.panel; radius: Math.min(Theme.k.panelRadius, height / 2)
                    x: px.value; width: pw.value; height: ph.value
                    y: win.bottom ? sheet.height - pe.value - height : pe.value
                    MouseArea { anchors.fill: parent }   // a click here is not a click beside it
                    Item {
                        anchors { fill: parent; margins: 1 }
                        clip: true
                        Loader {
                            id: body
                            focus: true
                            width: item?.implicitWidth ?? 0; height: ph.to
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: win.bottom ? 0 : parent.height - height
                            opacity: appear.value
                            Spring { id: appear; to: 1; omega: 26; zeta: 1; eps: 0.01 }
                        }
                    }
                }
            }
        }
    }
}
