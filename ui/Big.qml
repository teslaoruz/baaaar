// A square button with an icon and a word below.
import QtQuick
import qs.core

Card {
    id: root
    property string icon
    property string title
    property bool on: false
    property bool can: true
    property color ink: Theme.active
    property real size: 20
    signal clicked()
    height: 66
    opacity: can ? 1 : 0.4
    color: on ? ink : Theme.card
    Behavior on color { ColorAnimation { duration: 140 } }
    scale: press.pressed ? 0.98 : 1
    Column {
        anchors.centerIn: parent; spacing: 5
        Icon { name: root.icon; size: root.size; fill: root.on ? 1 : 0; color: root.on ? Theme.on(root.ink) : Theme.text; anchors.horizontalCenter: parent.horizontalCenter }
        Txt { text: root.title; size: 11.5; font.weight: 500; width: Math.min(implicitWidth, root.width - 8); color: root.on ? Theme.on(root.ink) : Theme.dim; anchors.horizontalCenter: parent.horizontalCenter }
    }
    Tap { id: press; label: root.title; enabled: root.can; activeFocusOnTab: root.can; Keys.onReturnPressed: root.clicked(); Keys.onSpacePressed: root.clicked(); onClicked: root.clicked() }
}
