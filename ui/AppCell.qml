// An app in the start menu.
import QtQuick
import qs.core

Item {
    id: root
    property var entry: null
    property bool on: false
    property bool pin: false
    signal picked()
    signal pointed()
    signal menu(real x, real y)
    Rectangle { anchors { fill: parent; margins: 3 } radius: 16; color: root.on ? Theme.track : "transparent"; border { width: root.on ? 1 : 0; color: Qt.alpha(Theme.text, 0.06) } }
    AppIcon { size: 44; y: 14; icon: root.entry?.icon ?? ""; name: root.entry?.name ?? ""; anchors.horizontalCenter: parent.horizontalCenter; scale: spot.pressed ? 0.94 : 1 }
    Txt { y: 66; width: parent.width - 14; text: root.entry?.name ?? ""; size: 12; font.weight: 500; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter }
    MouseArea {
        id: spot
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        Accessible.role: Accessible.Button; Accessible.name: root.entry?.name ?? ""
        onPositionChanged: root.pointed()
        onClicked: m => m.button === Qt.RightButton ? root.menu(m.x, m.y) : root.picked()
    }
}
