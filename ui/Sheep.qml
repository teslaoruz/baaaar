// The companion's face: a sheep. On the bar it looks over the edge from behind, with its paws on it; in a panel it is a whole head.
// It comes up with an amber dot when somebody needs you, and shuts its eyes with a green one when something is done.
// Its colours are its own: over the edge there is no bar behind it but whatever is on the screen, so it brings its own outline.
import QtQuick
import qs.core

Item {
    id: root
    property real size: 38            // how wide it is
    property bool peek: false
    property bool gone: false         // behind the bar
    property bool low: false          // only its wool and its paws show
    property bool stretch: false      // comes up a little: the pointer is on it
    property bool flip: false         // the bar is at the top, so it hangs down from it
    property string tone: ""          // warn, good
    property bool busy: false
    property bool thinking: false
    readonly property real u: size / 50
    readonly property real over: Math.ceil(33 * u)       // it never comes further over the edge than this
    readonly property color wool: "#fffdf7"
    readonly property color dark: "#2b2540"
    readonly property bool shut: blink || tone === "good" || (Sys.quiet && !tone)
    readonly property bool up: tone === "warn"
    property bool blink: false
    property int glance: 0            // -1, 0, 1
    width: size; height: peek ? over : 47 * u
    rotation: flip ? 180 : 0
    Accessible.ignored: true
    onBusyChanged: glance = 0
    // Each step redraws the bar, so there are few: a blink now and then, a look to the other side while somebody works.
    Timer {
        repeat: true; running: Config.c.motion.on && root.visible && !root.gone && !root.low && !root.tone
        interval: root.blink ? 130 : root.thinking ? 500 : root.busy ? 1800 : 9000
        onTriggered: { if (root.busy || root.thinking) { root.blink = false; root.glance = root.glance > 0 ? -1 : 1 } else root.blink = !root.blink }
    }
    Spring { id: rise; to: root.gone ? 0 : root.low ? 8 : root.up || root.stretch ? 32 : 28; omega: 20; zeta: 0.7 }

    /// A round shape; cx counts from the middle, cy from the edge it looks over.
    component Spot: Rectangle {
        property real cx
        property real cy
        property real w
        property real h: w
        width: w * root.u; height: h * root.u; radius: Math.min(width, height) / 2
        x: head.width / 2 + cx * root.u - width / 2; y: cy * root.u - height / 2
        antialiasing: true; color: root.wool
    }
    component Puffs: Repeater {
        property real rim: 0
        model: [[0, -17, 19], [-10.5, -14, 17], [10.5, -14, 17], [-16.5, -5, 14], [16.5, -5, 14], [-14, 4, 13], [14, 4, 13], [-8, 10, 13], [8, 10, 13], [0, 11, 13]]
        Spot { required property var modelData; cx: modelData[0]; cy: modelData[1]; w: modelData[2] + rim * 2; color: rim ? root.dark : root.wool }
    }
    Item {
        anchors.fill: parent
        clip: root.peek
        Item {
            id: head
            width: parent.width; y: root.peek ? parent.height + (28 - rise.value) * root.u : 28 * root.u
            Puffs { rim: 1.4 }
            Puffs {}
            Spot { cx: 0; cy: -2; w: 30; h: 30 }
            Repeater { model: [-1, 1]; Spot { required property int modelData; cx: modelData * 18; cy: root.up ? -12 : -6; w: 12.5; h: 7.4; rotation: modelData * (root.up ? -28 : 36); color: root.dark } }
            Spot { cx: 0; cy: -4; w: 19; h: 24; color: root.dark }
            Repeater { model: [[-5, -15.5, 8.8], [0, -16.5, 10], [5, -15.5, 8.8]]; Spot { required property var modelData; cx: modelData[0]; cy: modelData[1]; w: modelData[2] } }
            Repeater { model: [-1, 1]; Spot { required property int modelData; cx: modelData * 4.4 + root.glance * 1.8; cy: root.thinking ? -6.8 : -5.2; w: root.shut ? 5.6 : 5.4; h: root.shut ? 2 : 6.4 } }
            Spot { visible: root.tone !== ""; cx: 17; cy: -20; w: 13; color: root.tone === "warn" ? "#ff8a3d" : "#35b877"; border { width: 1.6 * root.u; color: root.dark } }
        }
    }
    Repeater {
        model: root.peek ? [-1, 1] : []
        Rectangle {
            required property int modelData
            readonly property real out: Math.max(0, Math.min(1, rise.value / 8))
            width: 10 * root.u; height: 12.4 * root.u * out; radius: width / 2; visible: out > 0.1
            x: root.width / 2 + modelData * 13 * root.u - width / 2; y: root.height - 3.6 * root.u * out
            antialiasing: true; color: root.wool; border { width: 1.4 * root.u; color: root.dark }
        }
    }
}
