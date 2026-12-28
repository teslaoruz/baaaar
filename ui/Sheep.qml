// The mascot: the sheep of the logo, in the colours of the bar. White on a dark bar, a black sheep on a light one.
// Its wool turns amber when somebody needs you and green when something is done. It looks around while there is work, and sleeps when it is to be quiet.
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
    readonly property color face: Theme.mix(Theme.back, ink, Theme.dark ? 0.56 : 0.4)
    readonly property bool shut: blink || tone === "good" || (Sys.quiet && !tone)
    readonly property real u: size / 46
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
    /// A round shape in the units of the logo.
    component Spot: Rectangle {
        property real cx
        property real cy
        property real w
        property real h: w
        width: w * root.u; height: h * root.u; radius: Math.min(width, height) / 2
        x: (cx - 9) * root.u - width / 2; y: (cy - 5) * root.u - height / 2
        antialiasing: true; color: root.wool
    }
    Repeater { model: [-1, 1]; Spot { required property int modelData; cx: 32 + modelData * 14; cy: root.tone === "warn" ? 25 : 29; w: 16; h: 8; rotation: modelData * (root.tone === "warn" ? -24 : 18); color: root.face } }
    Spot { cx: 32; cy: 33; w: 21; h: 30; color: root.face }
    Repeater { model: [[25, 20.5, 13.5], [32, 17.5, 17.5], [39, 20.5, 13.5], [28.5, 24, 8], [35.5, 24, 8]]; Spot { required property var modelData; cx: modelData[0]; cy: modelData[1]; w: modelData[2] } }
    Repeater { model: [-1, 1]; Spot { required property int modelData; cx: 32 + modelData * 4.8 + root.glance * 2; cy: root.thinking ? 32 : 34; w: root.tone === "warn" || root.shut ? 7 : 6; h: root.shut ? 2.4 : w; color: Theme.mix(Theme.back, root.ink, Theme.dark ? 0 : 1) } }
}
