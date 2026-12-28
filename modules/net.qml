import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    panel: "system"; tip: "Down " + L.bytes(Sys.down) + "/s, up " + L.bytes(Sys.up) + "/s"
    Loader {
        active: root.o.graph !== "none"; visible: active; width: 44; height: 18; anchors.verticalCenter: parent.verticalCenter
        source: "../ui/Graph.qml"
        onLoaded: { item.look = Qt.binding(() => root.o.graph); item.past = Qt.binding(() => Sys.netPast); item.peak = Qt.binding(() => Math.max(1e5, ...Sys.netPast)); item.ink = Qt.binding(() => root.ink) }
    }
    Repeater {
        model: root.o.text ? [["arrow_downward", Sys.down], ["arrow_upward", Sys.up]] : []
        Row {
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Icon { name: modelData[0]; size: 14; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: L.bytes(modelData[1]) + "/s"; like: "88.8 MB/s"; soft: true; size: 12.5; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
