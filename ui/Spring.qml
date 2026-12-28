// A number on a spring. It can be sent somewhere else at any moment and keeps its speed.
// Not a FrameAnimation: alone on a 165 Hz screen that draws 165 times a second, and every frame costs the same.
import QtQuick
import qs.core
import "../core/logic.js" as L

Timer {
    id: root
    interval: 16; repeat: true
    property real at: 0
    property real to: 0
    property real value: 0
    property real velocity: 0
    property real omega: 16
    property real zeta: 0.78
    property real eps: 0.3      // this close counts as there
    property bool live: false
    readonly property var m: Config.c.motion

    function put(v) { stop(); velocity = 0; value = v }
    function go() { if (!running) { at = Date.now() - interval; start() } }
    onToChanged: live && m.on ? go() : put(to)
    Component.onCompleted: { put(to); live = true }
    onTriggered: {
        const now = Date.now(), t = Math.min(0.034, Math.max(0.001, (now - at) / 1000))
        at = now
        const z = zeta < 1 ? Math.min(1, Math.max(0.25, 1 - (1 - zeta) * m.bounce)) : 1
        const [x, v] = L.spring(value, velocity, to, omega * m.speed, z, t)
        if (Math.abs(x - to) < eps && Math.abs(v) < eps * 20) put(to)
        else { value = x; velocity = v }
    }
}
