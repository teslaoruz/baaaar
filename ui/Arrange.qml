// The modules of the bar in three rows, and those not in use. Drag them, or use the arrow keys.
import QtQuick
import qs.core
import "../core/logic.js" as L

Column {
    id: root
    property string chosen: ""
    signal picked(string name)
    readonly property var rows: [["left", "Left"], ["center", "Middle"], ["right", "Right"], ["", "Not on the bar"]]
    readonly property var used: [].concat(Config.c.bar.left, Config.c.bar.center, Config.c.bar.right)
    readonly property var spare: Object.keys(L.MODULES).concat(Object.keys(Config.c.custom).map(n => "custom:" + n)).filter(n => !used.includes(n))
    function names(zone) { return zone ? Config.c.bar[zone] : spare }
    function move(name, zone, at) {
        const next = {}
        for (const z of ["left", "center", "right"]) next[z] = Config.c.bar[z].filter(n => n !== name)
        if (zone) next[zone].splice(at, 0, name)
        Config.change(L.merge(Config.own, { bar: next }))
    }
    spacing: 8
    Repeater {
        id: zones
        model: root.rows
        Card {
            id: zone
            required property var modelData
            required property int index
            readonly property string key: modelData[0]
            readonly property alias flow: flow
            property bool over: false
            width: root.width; height: Math.max(50, flow.height + 34)
            color: over ? Theme.track : Theme.card
            Txt { x: 12; y: 7; text: zone.modelData[1]; soft: true; size: 11.5 }
            Flow {
                id: flow
                x: 10; y: 26; width: parent.width - 20; spacing: 6
                move: Transition { NumberAnimation { properties: "x,y"; duration: Config.c.motion.on ? 160 : 0; easing.type: Easing.OutCubic } }
                Repeater {
                    model: root.names(zone.key)
                    Item {
                        id: slot
                        required property string modelData
                        width: chip.width; height: 30
                        z: grab.drag.active ? 10 : 0
                        Rectangle {
                            id: chip
                            readonly property bool on: root.chosen === slot.modelData
                            width: words.implicitWidth + 44; height: 30; radius: 10
                            color: on ? Theme.accent : grab.drag.active ? Theme.back : Theme.track
                            border { width: slot.activeFocus || grab.drag.active ? 2 : 0; color: Theme.accent }
                            Icon { x: 10; name: L.ICONS[slot.modelData] ?? "extension"; size: 16; color: chip.on ? words.color : zone.key ? Theme.ink(slot.modelData) : Theme.faint; anchors.verticalCenter: parent.verticalCenter }
                            Txt { id: words; x: 32; height: 30; text: L.MODULES[slot.modelData] ?? slot.modelData.replace("custom:", ""); size: 12.5; color: chip.on ? Theme.on(Theme.accent) : zone.key ? Theme.text : Theme.dim }
                            MouseArea {
                                id: grab
                                anchors.fill: parent
                                drag.target: chip; drag.threshold: 6
                                preventStealing: true
                                cursorShape: grab.drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                onPositionChanged: if (grab.drag.active) root.hover(chip.mapToItem(root, chip.width / 2, 15), false, slot.modelData)
                                onReleased: {
                                    const to = grab.drag.active ? root.hover(chip.mapToItem(root, chip.width / 2, 15), true, slot.modelData) : null
                                    chip.x = 0; chip.y = 0
                                    if (to) root.move(slot.modelData, to[0], to[1])
                                }
                                onCanceled: { chip.x = 0; chip.y = 0; root.hover(null, true, "") }
                                onClicked: root.picked(slot.modelData)
                            }
                        }
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: words.text + ", " + zone.modelData[1]
                        Keys.onReturnPressed: root.picked(modelData)
                        Keys.onDeletePressed: root.move(modelData, "", 0)
                        Keys.onLeftPressed: if (zone.key) root.move(modelData, zone.key, Math.max(0, root.names(zone.key).indexOf(modelData) - 1))
                        Keys.onRightPressed: if (zone.key) root.move(modelData, zone.key, root.names(zone.key).indexOf(modelData) + 1)
                        Keys.onUpPressed: root.move(modelData, root.rows[Math.max(0, zone.index - 1)][0], 99)
                        Keys.onDownPressed: root.move(modelData, root.rows[Math.min(3, zone.index + 1)][0], 99)
                    }
                }
            }
        }
    }
    /// Marks the row under `p`; returns [zone, position] of a chip dropped there.
    function hover(p, drop, name) {
        let to = null
        for (let i = 0; i < zones.count; i++) {
            const z = zones.itemAt(i), inside = !!p && p.y >= z.y - 4 && p.y < z.y + z.height + 4 && !to
            z.over = inside && !drop
            if (!inside) continue
            const others = z.flow.children.filter(c => c.modelData && c.modelData !== name)
            const q = z.flow.mapFromItem(root, p.x, p.y)
            to = [z.key, others.filter(c => c.y + 30 < q.y || (c.y <= q.y + 6 && c.x + c.width / 2 < q.x)).length]
        }
        return to
    }
}
