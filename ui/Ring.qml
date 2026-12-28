// A round gauge. `sweep` 1 is a whole ring; 0.75 leaves a gap below. It does not glide to a new value: one comes every
// other second, and gliding would keep everything drawing.
import QtQuick
import qs.core

ShaderEffect {
    id: root
    property real value: 0
    property real sweep: 1
    property real thick: 2.5
    property color ink: Theme.accent
    property color track: Theme.track
    property real px: 1 / Screen.devicePixelRatio
    property real side: Math.min(width, height)
    property vector4d from: Theme.v(ink)
    property vector4d to: Theme.v(ink)
    property vector4d rail: Theme.v(track)
    implicitWidth: 24; implicitHeight: 24
    fragmentShader: Theme.shader("arc")
}
