import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    panel: "quick"; page: "wifi"; tip: Sys.netName ? (o.name ? "" : Sys.netName) : "Not connected"
    Glyph { name: Sys.netIcon; size: 18; ink: root.ink; dull: !Sys.netName; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.o.name && !!Sys.netName; text: Sys.netName; width: Math.min(implicitWidth, root.o.width); anchors.verticalCenter: parent.verticalCenter }
    Reveal {
        open: root.open && !!Sys.netName; spacing: 3
        Icon { name: "arrow_downward"; size: 13; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: L.bytes(Sys.down) + "/s"; soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
        Item { width: 4; height: 1 }
        Icon { name: "arrow_upward"; size: 13; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: L.bytes(Sys.up) + "/s"; soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
    }
}
