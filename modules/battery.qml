import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    readonly property var b: Sys.battery
    readonly property real t: !b ? 0 : Sys.plugged ? b.timeToFull : b.timeToEmpty
    readonly property color face: b && b.percentage * 100 < o.low && !Sys.plugged ? Theme.bad : ink
    shown: !!b
    panel: "quick"; page: "battery"
    tip: "Battery " + L.percent(b?.percentage) + (t > 0 ? ", " + L.span(t) + (Sys.plugged ? " to full" : " left") : Sys.plugged ? ", plugged in" : "")
    Cell { visible: root.o.look === "shape"; words: root.o.percent; ink: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Icon { visible: root.o.look === "icon"; name: Sys.batteryIcon; size: 19; rotation: 90; color: root.face; anchors.verticalCenter: parent.verticalCenter }
    Ring { visible: root.o.look === "ring"; value: root.b?.percentage ?? 0; ink: root.face; anchors.verticalCenter: parent.verticalCenter; Icon { anchors.centerIn: parent; name: "bolt"; fill: 1; size: 13; color: Sys.plugged ? root.face : Theme.faint } }
    Txt { visible: root.o.look !== "shape" && root.o.percent; text: L.percent(root.b?.percentage); like: "88%"; anchors.verticalCenter: parent.verticalCenter }
    Reveal {
        open: root.open && root.t > 0
        Txt { text: L.span(root.t) + (Sys.plugged ? " to full" : " left"); soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
    }
}
