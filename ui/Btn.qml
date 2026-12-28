// A button with an icon, words, or both.
import QtQuick
import qs.core

Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    property string label: text     // for screen readers, when there are no words on it
    property bool on: false
    property bool flat: !text
    property real iconSize: 18
    property color ink: on ? Theme.on(Theme.active) : Theme.text
    signal clicked()

    implicitWidth: text ? row.implicitWidth + 26 : 32
    implicitHeight: 32
    radius: Math.min(height / 2, 9, Theme.k.panelRadius * 0.6)
    color: on ? Theme.active : flat ? "transparent" : Theme.track
    scale: press.pressed ? 0.97 : 1

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()

    Rectangle { anchors.fill: parent; radius: parent.radius; color: Theme.glow; visible: press.containsMouse }
    Rectangle { anchors { fill: parent; margins: -2 } radius: parent.radius + 2; color: "transparent"; border { width: 2; color: Theme.accent } visible: root.activeFocus }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon { visible: !!root.icon; name: root.icon; size: root.iconSize; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: !!root.text; text: root.text; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
