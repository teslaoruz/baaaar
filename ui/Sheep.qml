// The mascot: the sheep of the logo, in the colours of the bar. White on a dark bar, a black sheep on a light one.
// It turns amber when somebody needs you and green when something is done. It looks around while there is work, and sleeps when it is to be quiet.
import QtQuick
import qs.core

Item {
    id: root
    property real size: 24
    property color ink: Theme.text
    property string tone: ""          // warn, good
    property bool busy: false
    property bool thinking: false
    readonly property color wool: tone === "warn" ? Theme.warn : tone === "good" ? Theme.good : ink
    readonly property color face: Qt.alpha(Theme.back, 1)
    readonly property bool shut: blink || tone === "good" || (Sys.quiet && !tone)
    readonly property bool up: tone === "warn"
    readonly property real u: size / 48
    property bool blink: false
    property int glance: 0            // -1, 0, 1
    width: size; height: size
    Accessible.ignored: true
    onBusyChanged: glance = 0
    // Each step redraws the bar, so there are few: a blink now and then, a look to the other side while somebody works.
    Timer {
        repeat: true; running: Config.c.motion.on && root.visible && !root.tone
        interval: root.blink ? 130 : root.thinking ? 500 : root.busy ? 1800 : 9000
        onTriggered: { if (root.busy || root.thinking) { root.blink = false; root.glance = root.glance > 0 ? -1 : 1 } else root.blink = !root.blink }
    }
    /// A round shape; cx and cy count from the middle.
    component Spot: Rectangle {
        property real cx
        property real cy
        property real w
        property real h: w
        width: w * root.u; height: h * root.u; radius: Math.min(width, height) / 2
        x: root.width / 2 + cx * root.u - width / 2; y: root.height / 2 + cy * root.u - height / 2
        antialiasing: true; color: root.wool
    }
    // The wool, the ears and the face in it, the fringe, the eyes.
    Repeater { model: 9; Spot { required property int index; readonly property real a: index * 2 * Math.PI / 9 - Math.PI / 2; cx: 15.5 * Math.cos(a); cy: 13.5 * Math.sin(a); w: 16.4 } }
    Spot { cx: 0; cy: 0; w: 32; h: 28 }
    Repeater { model: [-1, 1]; Spot { required property int modelData; cx: modelData * 14.2; cy: root.up ? -2 : 1.2; w: 12.8; h: 7.4; rotation: modelData * (root.up ? -22 : 24); color: root.face } }
    Spot { cx: 0; cy: 4; w: 18.4; h: 24; color: root.face }
    Repeater { model: [[-6, -8, 9.2], [0, -8.6, 10.8], [6, -8, 9.2]]; Spot { required property var modelData; cx: modelData[0]; cy: modelData[1]; w: modelData[2] } }
    Repeater { model: [-1, 1]; Spot { required property int modelData; cx: modelData * 4.2 + root.glance * 1.8; cy: root.thinking ? 1.6 : 3; w: root.shut ? 5.4 : 4.8; h: root.shut ? 1.9 : 5.4 } }
}
