import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    readonly property real day: (Sys.claude?.limits?.five_hour?.used ?? 0) / 100
    readonly property real week: (Sys.claude?.limits?.seven_day?.used ?? 0) / 100
    readonly property bool remains: o.count === "left"
    function count(v) { return remains ? 1 - v : v }
    shown: !!Sys.claude?.limits
    urgent: day >= 0.9 || week >= 0.9
    panel: "claude"; tip: "Claude: session " + L.percent(count(day)) + ", week " + L.percent(count(week)) + (remains ? " left" : " used")
    Glyph { visible: root.o.graph === "icon"; name: "data_usage"; size: 18; ink: Theme.load(Math.max(root.day, root.week), root.ink); anchors.verticalCenter: parent.verticalCenter }
    Item {
        visible: root.o.graph === "rings"
        width: 24; height: 24
        anchors.verticalCenter: parent.verticalCenter
        Ring { anchors.fill: parent; thick: 2.5; value: root.count(root.day); ink: Theme.load(root.day, root.ink) }
        Ring { anchors { fill: parent; margins: 4.5 } thick: 2.5; value: root.count(root.week); ink: Theme.load(root.week, Theme.dim) }
        // There while it is at work. It stays still: whatever moves all the time keeps the bar drawing.
        Rectangle {
            anchors.centerIn: parent; width: 5; height: 5; radius: 2.5
            color: Agents.gist?.tone === "warn" ? Theme.warn : root.ink
            visible: Agents.working > 0 || Agents.gist?.tone === "warn"
        }
    }
    Txt { visible: root.o.text; text: L.percent(root.count(root.day)); like: "88%"; anchors.verticalCenter: parent.verticalCenter }
}
