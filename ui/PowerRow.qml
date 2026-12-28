// Lock, sleep, restart, shut down …: small buttons that say what they are when pointed at. What cannot be undone asks once.
import QtQuick
import qs.core

Row {
    id: root
    required property var bar
    property string sure: ""
    property color ink: Theme.text
    spacing: 2
    Timer { id: again; interval: 4000; onTriggered: root.sure = "" }
    Repeater {
        model: Acts.powers
        Rectangle {
            id: one
            required property string modelData
            readonly property var act: Acts.all[modelData]
            readonly property bool sure: root.sure === modelData
            readonly property bool wide: sure || spot.containsMouse || activeFocus
            function press() { if (act.sure && !sure) { root.sure = modelData; again.restart() } else { root.bar.close(); act.run() } }
            width: wide ? words.implicitWidth + 46 : 32; height: 32; radius: Math.min(9, height / 2)
            color: sure ? Theme.bad : wide ? Theme.track : "transparent"
            clip: true
            Behavior on width { enabled: Config.c.motion.on; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }
            Icon { x: 7; name: one.act.icon; fill: one.sure ? 1 : 0; color: one.sure ? Theme.on(Theme.bad) : root.ink; anchors.verticalCenter: parent.verticalCenter }
            Txt { id: words; x: 33; height: parent.height; text: one.sure ? one.act.title + "?" : one.act.title; color: one.sure ? Theme.on(Theme.bad) : root.ink; opacity: one.wide ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: words.text
            Keys.onReturnPressed: press()
            Keys.onSpacePressed: press()
            MouseArea { id: spot; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: one.press() }
        }
    }
}
