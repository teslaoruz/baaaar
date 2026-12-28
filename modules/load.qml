// Processor, memory, graphics, temperature and disk: a number with a past.
import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    panel: "system"
    readonly property var is: ({
        cpu: { v: Sys.cpu, past: Sys.cpuPast, icon: "memory", name: "Processor" },
        memory: { v: Sys.memUsed / Sys.memTotal, past: Sys.memPast, icon: "memory_alt", name: "Memory", say: o.amount ? L.bytes(Sys.memUsed) : "" },
        gpu: { v: Sys.gpu, past: Sys.gpuPast, icon: "videogame_asset", name: "Graphics", gone: !Sys.gpuFile },
        temp: { v: Sys.temp / 100, past: Sys.tempPast, icon: "thermometer", name: "Temperature", say: Math.round(Sys.temp) + "°", gone: !Sys.tempFile },
        disk: { v: 1 - Sys.diskFree / Sys.diskTotal, past: [], icon: "hard_drive", name: "Disk", say: L.bytes(Sys.diskFree), more: "free" }
    })[kind]
    shown: !is.gone
    urgent: is.v > 0.92 && kind !== "cpu" && kind !== "gpu"      // those two are often busy, and that is fine
    tip: is.name + " " + (is.say || L.percent(is.v)) + (is.more ? " " + is.more : "")
    readonly property color hot: Theme.load(is.v, ink)
    readonly property bool ring: o.graph === "ring"
    Glyph { visible: !root.ring; name: root.is.icon; ink: root.hot; size: 18; anchors.verticalCenter: parent.verticalCenter }
    Ring { visible: root.ring; implicitWidth: 24; implicitHeight: 24; value: root.is.v; ink: root.hot; anchors.verticalCenter: parent.verticalCenter; Icon { anchors.centerIn: parent; name: root.is.icon; size: 12; color: Theme.dim } }
    Txt { visible: root.o.text; text: root.is.say || L.percent(root.is.v); like: root.kind === "disk" ? "" : root.is.say ? "88°" : "88%"; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.o.text && !!root.is.more; text: root.is.more ?? ""; soft: true; size: 12; anchors.verticalCenter: parent.verticalCenter }
    // By its file, so that the library for shapes is only loaded where there is a graph.
    Loader {
        active: root.o.graph === "line" || root.o.graph === "bars"; visible: active; width: 44; height: 18; anchors.verticalCenter: parent.verticalCenter
        source: "../ui/Graph.qml"
        onLoaded: { item.look = Qt.binding(() => root.o.graph); item.past = Qt.binding(() => root.is.past); item.ink = Qt.binding(() => root.hot) }
    }
}
