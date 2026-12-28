// A text whose letters roll when they change, like the date on a watch.
import QtQuick
import qs.core

Row {
    id: root
    property string text: ""
    property real size: 14
    property color color: Theme.text
    property bool on: true
    Accessible.role: Accessible.StaticText
    Accessible.name: text
    Repeater {
        model: root.text.length
        Item {
            id: cell
            required property int index
            readonly property string now: root.text[index] ?? ""
            property string shown: now
            property string old: ""
            onNowChanged: { if (!root.on || !Config.c.motion.on) { shown = now; return } old = shown; shown = now; turn.restart() }
            width: Math.ceil(room.advanceWidth); height: face.implicitHeight; clip: turn.running
            TextMetrics { id: room; font: face.font; text: /\d/.test(cell.now) ? "0" : cell.now }
            Txt { id: face; size: root.size; color: root.color; text: cell.shown; width: parent.width; horizontalAlignment: Text.AlignHCenter }
            Txt { id: gone; visible: turn.running; size: root.size; color: root.color; text: cell.old; width: parent.width; horizontalAlignment: Text.AlignHCenter }
            ParallelAnimation {
                id: turn
                NumberAnimation { target: face; property: "y"; from: face.implicitHeight; to: 0; duration: 420; easing.type: Easing.OutQuint }
                NumberAnimation { target: gone; property: "y"; from: 0; to: -face.implicitHeight; duration: 420; easing.type: Easing.OutQuint }
            }
        }
    }
}
