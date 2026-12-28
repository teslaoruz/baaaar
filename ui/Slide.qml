// A slider. `thick` is the one of the quick settings, with its icon inside.
import QtQuick
import qs.core

Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0
    property bool thick: false
    property string icon: ""
    property string label: ""
    property string words: ""         // said at the far end of a thick one
    property color ink: Theme.accent
    readonly property real part: Math.min(1, Math.max(0, (value - from) / (to - from || 1)))
    signal moved(real v)
    signal iconClicked()

    implicitWidth: 200
    implicitHeight: thick ? 38 : 20
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Keys.onLeftPressed: nudge(-1)
    Keys.onRightPressed: nudge(1)
    function nudge(d) { send(value + d * (step || (to - from) / 20)) }
    function send(v) {
        v = Math.min(to, Math.max(from, v))
        moved(step ? Math.round(v / step) * step : v)
    }

    Rectangle {
        id: line
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: root.thick ? root.height : 3
        radius: root.thick ? Math.min(12, Theme.k.panelRadius * 0.7) : height / 2
        color: Theme.track
        border { width: root.activeFocus ? 2 : 0; color: Theme.text }
        Rectangle {
            height: parent.height; radius: parent.radius
            width: root.thick ? height + (parent.width - height) * root.part : parent.width * root.part
            color: root.ink
            Behavior on width { enabled: !drag.pressed && Config.c.motion.on; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }
        Txt { visible: root.thick && !!root.words; anchors { right: parent.right; rightMargin: 14 } height: parent.height; text: root.words; size: 12.5; color: root.part > 0.86 ? Theme.on(root.ink) : Theme.dim }
    }
    Rectangle {
        visible: !root.thick
        width: 13; height: 13; radius: 6.5
        x: (root.width - width) * root.part
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.dark ? "#ffffff" : root.ink
        border { width: drag.containsMouse || drag.pressed ? 4 : 0; color: Qt.alpha(root.ink, 0.35) }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        function at(x) { root.send(root.from + (root.to - root.from) * (root.thick ? (x - height / 2) / (width - height) : x / width)) }
        onPressed: m => at(m.x)
        onPositionChanged: m => { if (pressed) at(m.x) }
        onWheel: w => root.nudge(w.angleDelta.y > 0 ? 1 : -1)
    }
    Icon {
        visible: root.thick
        name: root.icon
        x: 12; size: 19
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.on(root.ink)
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: root.iconClicked() }
    }
}
