import QtQuick
import qs.core

Rectangle {
    id: root
    property bool on: false
    property string label: ""
    signal clicked()
    implicitWidth: 40; implicitHeight: 24; radius: 12
    color: on ? Theme.accent : Theme.track
    Behavior on color { ColorAnimation { duration: 140 } }
    border { width: activeFocus ? 2 : 0; color: Theme.text }
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    Keys.onSpacePressed: clicked()
    Rectangle {
        width: press.pressed ? 21 : 18; height: 18; radius: 9; y: 3
        Behavior on width { NumberAnimation { duration: 110 } }
        x: knob.value
        color: root.on ? Theme.on(Theme.accent) : Theme.text
        Spring { id: knob; to: root.on ? 19 : 3; omega: 26 }
    }
    MouseArea { id: press; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
