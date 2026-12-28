// The companion's mark: the sheep, or a core for itself and a ring with one piece for each agent. Colour is only used for what matters:
// amber needs you, green is done and not looked at yet. The ring makes a quarter turn every few seconds while somebody works, and turns steadily while it thinks.
import QtQuick
import qs.core

Item {
    id: root
    property real size: 22
    property color ink: Theme.text
    property string look: Companion.o.mark
    readonly property var list: Agents.sessions.slice(0, 6)
    readonly property int n: Math.max(1, list.length)
    readonly property bool busy: (Agents.working > 0 || Companion.thinking) && Config.c.motion.on && visible
    readonly property string tone: Agents.gist?.tone ?? ""
    readonly property color core: tone === "warn" ? Theme.warn : tone === "good" ? Theme.good : Theme.quiet ? Theme.active : ink
    property real turn: 0
    readonly property real swell: busy ? 0.5 + 0.5 * Math.cos(turn * 4 * Math.PI / 180) : 1      // 0..1
    function hue(s) { return !s ? Qt.alpha(ink, 0.42) : s.state === "waiting" ? Theme.warn : s.state === "done" && !s.seen ? Theme.good : s.state === "working" ? ink : Qt.alpha(ink, 0.3) }
    width: size; height: size
    Accessible.ignored: true
    // Each step redraws the bar, so it rests between the turns and takes 20 steps a second, not the 165 the screen could show.
    Timer {
        property int step: 0
        property real from: 0
        interval: Companion.thinking ? 80 : step ? 55 : 5000; repeat: true; running: root.busy && root.look !== "sheep"
        onTriggered: {
            if (Companion.thinking) { step = 0; root.turn = (root.turn + 12) % 360; return }
            if (!step) from = root.turn
            step = (step + 1) % 8
            const t = (step || 8) / 8, to = Math.floor(from / 90 + 1) * 90
            root.turn = (from + (to - from) * t * t * (3 - 2 * t)) % 360
        }
    }

    Sheep { visible: root.look === "sheep"; anchors.centerIn: parent; size: root.size * 1.25; tone: root.tone; busy: Agents.working > 0; thinking: Companion.thinking }
    Item {
        id: ring
        visible: root.look === "ring"
        anchors.fill: parent
        rotation: root.turn
        readonly property real thick: Math.max(1.5, root.size * 0.078)
        readonly property real gap: root.n > 1 ? 30 : root.busy ? 80 : 0
        Repeater {
            model: root.n
            Ring {
                required property int index
                anchors.fill: parent
                rotation: (index * 360 + ring.gap * root.n / 2) / root.n
                thick: ring.thick; ink: root.hue(root.list[index]); track: "transparent"
                value: 1 / root.n - ring.gap / 360
            }
        }
    }
    Rectangle {
        visible: root.look === "ring" || root.look === "dot"
        anchors.centerIn: parent
        width: Math.round(root.size * (root.look === "dot" ? 0.46 : 0.3) / 2) * 2; height: width; radius: width / 2
        color: root.core
        opacity: Companion.thinking || root.look === "dot" ? 0.35 + 0.65 * root.swell : 1
    }
    Row {
        visible: root.look === "bars"
        anchors.centerIn: parent; spacing: Math.max(2, Math.round(root.size * 0.11))
        Repeater {
            model: Math.max(3, Math.min(5, root.list.length))
            Rectangle {
                required property int index
                readonly property var s: root.list[index]
                readonly property bool moves: root.busy && (Companion.thinking || s?.state === "working")
                width: Math.max(2, Math.round(root.size * 0.12)); radius: width / 2; anchors.verticalCenter: parent.verticalCenter
                height: root.size * (moves ? 0.42 + 0.34 * Math.sin((root.turn * 4 + index * 70) * Math.PI / 180) : s && root.hue(s) !== Qt.alpha(root.ink, 0.3) ? 0.7 : 0.36)
                color: root.hue(s)
            }
        }
    }
}
