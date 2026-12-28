// What is being heard, as bars. Without cava there is none, and a made-up one would be a lie.
import QtQuick
import qs.core

Row {
    id: root
    property int bars: 5
    property color ink: Theme.accent
    property real thick: 3
    spacing: 2.5
    Repeater {
        model: root.bars
        Rectangle {
            required property int index
            readonly property real v: Math.min(1, Sys.wave[Math.floor(index * 12 / root.bars)] ?? 0)
            width: root.thick; radius: width / 2; height: Math.max(root.thick, Math.round(root.height * v))
            anchors.verticalCenter: parent.verticalCenter
            color: root.ink
        }
    }
}
