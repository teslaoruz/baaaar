// The sky outside (shaders/sky.frag), moving only while it is seen.
import QtQuick
import qs.core

ShaderEffect {
    id: root
    readonly property var h: Sys.heaven
    property real time: 0
    property real day: h.day
    property real dusk: h.dusk
    property real cloud: h.cloud
    property real rain: h.rain
    property real snow: h.snow
    property real fog: h.fog
    property real storm: h.storm
    property real radius: 16
    property real px: 1 / Screen.devicePixelRatio
    property vector2d size: Qt.vector2d(width, height)
    fragmentShader: Theme.shader("sky")
    Timer { interval: 50; repeat: true; running: root.visible && Config.c.motion.on; onTriggered: root.time += 0.05 }
}
