// How much of something: a thin line, filled.
import QtQuick
import qs.core

Rectangle {
    id: root
    property real value: 0
    property real start: 0
    property color ink: Theme.accent
    implicitHeight: 4; radius: height / 2; color: Theme.track
    Rectangle {
        x: parent.width * root.start; width: Math.max(root.value > 0 ? height : 0, parent.width * Math.min(1, root.value)); height: parent.height; radius: height / 2
        color: root.ink
    }
}
