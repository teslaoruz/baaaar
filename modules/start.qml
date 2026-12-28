import QtQuick
import Quickshell
import qs.core
import qs.ui

Mod {
    id: root
    readonly property color lit: Theme.quiet && !Config.c.colors.start ? Theme.active : ink
    panel: "launcher"; tip: "Apps and search"; pad: Config.c.mod.apps.plate ? 6 : Math.max(6, bar.b.padding - 2)
    onClicked: b => { if (b === Qt.MiddleButton) bar.toggle("session", parent.parent.parent) }
    Item {
        readonly property real side: Config.c.mod.apps.plate ? Math.min(Config.c.mod.apps.size, root.bar.b.height - 12) : 20
        width: side; height: side; anchors.verticalCenter: parent.verticalCenter
        Plate { visible: Config.c.mod.apps.plate && !logo.visible; size: parent.side }
        Image { id: logo; visible: root.o.icon === "sheep"; anchors.fill: parent; source: "file://" + Quickshell.shellPath("assets/sheep.svg"); sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio) }
        Icon { visible: !!root.o.icon && !logo.visible; name: root.o.icon; size: 20; color: root.lit; anchors.centerIn: parent }
        // Four squares.
        Grid {
            visible: !root.o.icon
            columns: 2; spacing: 2.5; anchors.centerIn: parent
            Repeater { model: 4; Rectangle { width: 6.5; height: 6.5; radius: 2; color: root.lit } }
        }
    }
}
