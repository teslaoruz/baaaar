// A battery as full as it is, drawn like the icons beside it, with its number next to it.
import QtQuick
import Quickshell.Widgets
import qs.core

Row {
    id: root
    property real value: Sys.battery?.percentage ?? 0
    property bool words: true
    property color ink: Theme.good
    readonly property color face: Sys.plugged ? Theme.good : value * 100 < Config.c.mod.battery.low ? Theme.bad : ink
    spacing: 6
    Item {
        width: 25; height: 13; anchors.verticalCenter: parent.verticalCenter
        ClippingRectangle {
            width: 22; height: 13; radius: 4; color: Qt.alpha(root.face, 0.3)
            Rectangle { width: parent.width * root.value; height: parent.height; color: root.face }
        }
        Rectangle { x: 23; width: 2; height: 5; radius: 1; color: Qt.alpha(root.face, root.value > 0.98 ? 1 : 0.45); anchors.verticalCenter: parent.verticalCenter }
        Icon { visible: Sys.plugged; x: 4; name: "bolt"; fill: 1; size: 14; color: root.value > 0.5 ? Theme.on(root.face) : Theme.text; anchors.verticalCenter: parent.verticalCenter }
    }
    Txt { visible: root.words; text: Math.round(root.value * 100); like: "88"; anchors.verticalCenter: parent.verticalCenter }
}
