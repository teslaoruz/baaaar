// The recent past of a number: a line or bars. `peak` is the value at the upper edge, `marks` draws lines behind it.
import QtQuick
import QtQuick.Shapes
import qs.core
import "../core/logic.js" as L

Item {
    id: root
    property var past: []
    property real peak: 1
    property string look: "line"
    property int count: 26
    property int marks: 0
    property bool dot: false
    property bool filled: true
    property real thick: 1.4
    property color ink: Theme.accent
    readonly property var tail: Array(count).fill(0).concat(past).slice(-count).map(v => Math.min(1, v / (peak || 1)))
    Repeater { model: root.marks; Rectangle { required property int index; width: root.width; height: 1; y: Math.round(index * (root.height - 1) / Math.max(1, root.marks - 1)); color: Qt.alpha(Theme.text, 0.06) } }
    Shape {
        anchors.fill: parent
        visible: root.look === "line"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient { y1: 0; y2: root.height; GradientStop { position: 0; color: Qt.alpha(root.ink, root.filled ? 0.16 : 0) } GradientStop { position: 1; color: Qt.alpha(root.ink, 0) } }
            PathPolyline { path: [Qt.point(0, root.height)].concat(line.points, [Qt.point(root.width, root.height)]) }
        }
        ShapePath {
            id: line
            readonly property var points: { const c = L.curve(root.tail, 3); return c.map((v, i) => Qt.point(i * root.width / (c.length - 1), 1.5 + (root.height - 3) * (1 - v))) }
            strokeColor: root.ink; strokeWidth: root.thick; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
            PathPolyline { path: line.points }
        }
    }
    Rectangle { visible: root.dot && root.look === "line"; width: 7; height: 7; radius: 3.5; color: root.ink; border { width: 2; color: Theme.back } x: root.width - 4; y: 1.5 + (root.height - 3) * (1 - root.tail[root.count - 1]) - 3.5 }
    Row {
        anchors.fill: parent
        visible: root.look === "bars"
        spacing: 2
        Repeater {
            model: root.look === "bars" ? Math.floor(root.width / 5) : 0
            Rectangle {
                required property int index
                readonly property real v: root.tail[root.count - Math.floor(root.width / 5) + index] ?? 0
                width: 3; radius: 1.5; height: Math.max(3, root.height * v)
                anchors.bottom: parent.bottom
                color: Qt.alpha(root.ink, 0.4 + 0.6 * v)
            }
        }
    }
}
