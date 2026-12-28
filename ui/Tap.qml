// Makes its parent a button without changing how it looks, except for a glow.
import QtQuick
import qs.core

MouseArea {
    id: root
    property string label: ""
    property real radius: parent.radius || 9
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: label
    Rectangle { anchors.fill: parent; visible: root.activeFocus; radius: root.radius; color: "transparent"; border { width: 2; color: Theme.accent } }
    Rectangle { anchors.fill: parent; radius: root.radius; color: root.pressed ? Theme.track : Theme.glow; visible: root.containsMouse }     // no fade: under a moving mouse every fade draws at the full rate of the screen
}
