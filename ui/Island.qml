// One module on the bar, with its place and its surface.
import QtQuick
import Quickshell
import qs.core
import "../core/logic.js" as L

Item {
    id: root
    required property string modelData
    required property var bar
    readonly property string name: modelData
    readonly property var mod: loader.item
    readonly property bool tucked: bar.folds && name !== "more" && bar.b.tucked.includes(name)
    readonly property bool shown: (mod?.shown ?? false) && (!tucked || bar.unfolded || mod.urgent)
    /// The island this one sits on, if it rides.
    readonly property var perch: shown && mod?.rides ? bar.perch(name) : null
    readonly property real want: perch ? 0 : shown ? Math.ceil(mod.implicitWidth + mod.pad * 2 - 0.05) : 0
    readonly property bool alone: !perch && (bar.b.join === "islands" || bar.b.capsules) && !/^(spacer|divider)2?$/.test(name)
    readonly property bool capsule: bar.b.capsules && bar.b.join !== "islands"
    readonly property real grow: !alone || !mod ? 0 : capsule ? -5 : mod.grow
    readonly property real reach: mod?.reach ?? 0
    readonly property real lead: bar.bottom ? reach : 0      // what of that is above it
    readonly property bool hovered: hover.hovered
    readonly property alias glass: glass
    readonly property string tip: mod?.tip ?? ""
    onTipChanged: if (bar.hinted === root) tip ? bar.hintText = tip : bar.hint(null)

    x: perch ? perch.x + Math.max((perch.width - width) / 2, perch.width - width - 9) : place.value
    y: perch && !bar.bottom ? bar.b.height : -grow - lead
    width: perch ? mod.rides : size.value
    height: (perch ? 0 : bar.b.height + grow * 2) + reach
    visible: width > 1
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140 } }
    Spring { id: place; to: root.bar.xs[root.name] === undefined ? value : root.bar.xs[root.name] + root.bar.b.ends; omega: 18; zeta: 0.85 }
    Spring { id: size; to: root.want; omega: 18; zeta: 0.85 }
    // The first place is not a journey.
    onShownChanged: if (shown && size.value < 1) Qt.callLater(() => { place.put(place.to); size.put(size.to) })

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (root.mod) root.mod.hovered = hovered
            if (hovered && !root.perch) root.bar.held = { name: root.name, x: Math.round(place.value - root.bar.b.ends) }
            if (!hovered) root.bar.unhint(root)
            else if (root.tip) root.bar.hint(root, root.tip)
            hovered ? unfold.restart() : unfold.stop()
            if (!hovered && root.mod) root.mod.open = false
        }
    }
    Timer { id: unfold; interval: 130; onTriggered: if (Config.c.motion.unfold && !root.bar.open && root.bar.spare() > 150) { root.mod.open = true; if (!root.mod.tip) root.bar.hint(null) } }
    /// What the user put on this gesture, if anything.
    function mine(gesture) {
        const what = Config.c.on[root.name]?.[gesture]
        if (what) Acts.gesture(what, root.bar, root)
        return !!what
    }
    Item {
        anchors { fill: parent; topMargin: root.lead; bottomMargin: root.reach - root.lead }
        Glass { id: glass; anchors.fill: parent; visible: root.alone; inner: root.capsule; fill: root.capsule ? Qt.alpha(Theme.text, 0.07) : Theme.island }
        Rectangle {
            anchors { fill: parent; margins: root.alone ? 0 : 3 }
            radius: root.alone ? glass.radius : Math.min(glass.radius, height / 2, 10)
            color: root.bar.panel && root.bar.origin === root ? Theme.track : Theme.glow
            visible: !root.perch && !!root.mod?.panel && (hover.hovered || (!!root.bar.panel && root.bar.origin === root))
        }
        MouseArea {
            id: press
            anchors { fill: parent; topMargin: -root.lead; bottomMargin: root.lead - root.reach }
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            Accessible.role: Accessible.Button
            Accessible.name: root.mod?.tip || root.name
            onClicked: m => {
                root.bar.hint(null)
                root.mod.open = false
                if (root.mine(m.button === Qt.LeftButton ? "left" : m.button === Qt.RightButton ? "right" : "middle")) return
                if (m.button === Qt.LeftButton && root.mod.panel) root.bar.toggle(root.mod.panel, root, root.mod.page)
                else if (m.button === Qt.RightButton) root.bar.toggle("module", root, root.name)
                root.mod.clicked(m.button)
            }
            onWheel: w => { if (!root.mine(w.angleDelta.y > 0 ? "up" : "down")) root.mod.wheel(w.angleDelta.y > 0 ? 1 : -1) }
        }
        // Something held over the bar: the companion and the apps do something with it themselves, everywhere else it goes on the shelf.
        DropArea {
            id: landing
            anchors.fill: press
            onPositionChanged: d => d.accept(Qt.CopyAction)      // never a move: the file stays where it is
            onEntered: d => { d.accept(Qt.CopyAction); root.bar.hint(root, root.name === "companion" ? "Ask " + Companion.name + " about it" : root.name === "apps" ? "" : "Put it on the shelf") }
            onExited: root.bar.hint(null)
            onDropped: d => { root.bar.hint(null); root.mod.give ? root.mod.give(d) : Shelf.take(d) }
        }
        Rectangle { visible: landing.containsDrag; anchors.fill: landing; radius: glass.radius; color: Qt.alpha(Theme.accent, 0.2); border { width: 2; color: Theme.accent } }
        Loader { id: loader; anchors.horizontalCenter: parent.horizontalCenter; height: parent.height }
    }
    Component.onCompleted: loader.setSource(Quickshell.shellPath("modules/" + L.file(name) + ".qml"), { bar: root.bar, kind: name })
}
