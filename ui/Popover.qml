// A small menu inside a panel, where the pointer is. `lines`: { icon, text, run, bad } or null for a gap.
import QtQuick
import qs.core

MouseArea {
    id: root
    property var lines: []
    property real atX: 0
    property real atY: 0
    readonly property bool open: lines.length > 0
    function show(item, x, y, what) { const p = item.mapToItem(root, x, y); atX = p.x; atY = p.y; lines = what }
    anchors.fill: parent
    enabled: open; visible: box.opacity > 0; z: 50
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: open
    onClicked: lines = []
    onWheel: lines = []
    Glass {
        id: box
        property var kept: []
        Connections { target: root; function onLinesChanged() { if (root.lines.length) box.kept = root.lines } }
        width: 236; height: column.height + 12; radius: Math.min(16, Theme.k.panelRadius); fill: Theme.mix(Theme.back, Theme.text, Theme.dark ? 0.07 : 0.0)
        x: Math.max(0, Math.min(root.atX, root.width - width)); y: Math.max(0, Math.min(root.atY, root.height - height))
        opacity: root.open ? 1 : 0; scale: root.open ? 1 : 0.985; transformOrigin: Item.TopLeft
        Behavior on opacity { NumberAnimation { duration: Config.c.motion.on ? 110 : 0 } }
        Behavior on scale { NumberAnimation { duration: Config.c.motion.on ? 140 : 0; easing.type: Easing.OutCubic } }
        Column {
            id: column
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: box.kept.length
                Loader {
                    id: one
                    required property int index
                    readonly property var line: box.kept[index] ?? null
                    width: column.width
                    sourceComponent: line ? entry : gap
                    Component { id: gap; MenuGap {} }
                    Component { id: entry; MenuLine { icon: one.line?.icon ?? ""; text: one.line?.text ?? ""; bad: !!one.line?.bad; onClicked: { const run = one.line.run; root.lines = []; run() } } }
                }
            }
        }
    }
}
