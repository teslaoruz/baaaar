import QtQuick
import Quickshell.Io
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 448
    property var busiest: []
    Component.onCompleted: Sys.watchers++
    Component.onDestruction: Sys.watchers--
    Process {
        id: ps
        // The second reading of top is the load now; the first, like that of ps, is the average since a program started.
        // Added up by name, or a browser would be thirty small things.
        command: ["sh", "-c", `LC_ALL=C top -b -n 2 -d 1 -w 200 | awk '
            /^ *PID/ { n++; next }
            n == 2 && NF > 11 { r = $6; if (r ~ /m$/) r *= 1024; if (r ~ /g$/) r *= 1048576; m[$12] += r; c[$12] += $9 }
            END { for (p in m) print int(m[p]), c[p], p }' | sort -rn | head -5; nproc`]
        stdout: StdioCollector { onStreamFinished: {
            const l = text.trim().split("\n"), cores = +l.pop()
            root.busiest = l.map(l => { const p = l.split(" "); return { mem: +p[0] * 1024, cpu: +p[1] / cores, name: p[2] } })
        } }
    }
    Timer { interval: 3000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ps.running = true }

    component Gauge: Item {
        id: gauge
        property string title
        property string icon
        property string value
        property string more
        property real part: 0
        width: (root.inner - 24) / 4; height: 128
        Ring {
            id: dial
            y: 4; implicitWidth: 86; implicitHeight: 86; thick: 8; sweep: 0.76; value: gauge.part; ink: Theme.load(gauge.part, Theme.tone("cpu")); anchors.horizontalCenter: parent.horizontalCenter
            Txt { anchors.centerIn: parent; text: gauge.value; size: 19 }
            Icon { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 } name: gauge.icon; size: 16; color: Theme.dim }
        }
        Txt { y: 93; anchors.horizontalCenter: parent.horizontalCenter; text: gauge.title; size: 12.5 }
        Txt { y: 110; anchors.horizontalCenter: parent.horizontalCenter; text: gauge.more; soft: true; size: 11.5 }
    }
    Head { title: "System"; Txt { text: Sys.uptime ? "On for " + L.span(Sys.uptime) : ""; soft: true; anchors.verticalCenter: parent.verticalCenter } }
    Row {
        spacing: 8
        Gauge { title: "Processor"; icon: "memory"; value: L.percent(Sys.cpu); part: Sys.cpu; more: Sys.cores.length ? Sys.cores.length + " threads" : "" }
        Gauge { title: "Memory"; icon: "memory_alt"; value: L.percent(Sys.memUsed / Sys.memTotal); part: Sys.memUsed / Sys.memTotal; more: L.bytes(Sys.memUsed) }
        Gauge { visible: !!Sys.gpuFile; title: "Graphics"; icon: "videogame_asset"; value: L.percent(Sys.gpu); part: Sys.gpu }
        Gauge { visible: !!Sys.tempFile; title: "Temperature"; icon: "thermometer"; value: Math.round(Sys.temp) + "°"; part: Sys.temp / 100 }
    }
    Card {
        width: root.inner; height: 78
        Txt { x: 14; y: 10; text: "Each thread"; soft: true; size: 12 }
        Row {
            id: threads
            x: 14; y: 32; height: 34; width: parent.width - 28; spacing: 4
            Repeater {
                model: Sys.cores.length
                Rectangle {
                    required property int index
                    readonly property real v: Sys.cores[index] ?? 0
                    width: (threads.width - (Sys.cores.length - 1) * 4) / Sys.cores.length; height: 34; radius: Math.min(4, width / 2); color: Theme.track
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius; height: Math.max(3, 34 * parent.v); color: Theme.load(parent.v, Theme.tone("cpu")) }
                }
            }
        }
    }
    Card {
        width: root.inner; height: 112
        readonly property real peak: Math.max(1e5, ...Sys.downPast, ...Sys.upPast)
        id: wire
        Row {
            x: 14; y: 10; spacing: 16
            Repeater {
                model: [["arrow_downward", Sys.down, Theme.tone("network")], ["arrow_upward", Sys.up, Theme.tone("volume")]]
                Row { required property var modelData; spacing: 5; Icon { name: modelData[0]; size: 16; color: modelData[2]; anchors.verticalCenter: parent.verticalCenter } Txt { text: L.bytes(modelData[1]) + "/s"; like: "888.8 MB/s"; anchors.verticalCenter: parent.verticalCenter } }
            }
        }
        Txt { anchors { right: parent.right; rightMargin: 14 } y: 11; text: Sys.netName; soft: true; size: 12 }
        Graph { x: 14; y: 38; width: parent.width - 28; height: 62; count: 40; marks: 3; past: Sys.downPast; peak: wire.peak; ink: Theme.tone("network") }
        Graph { x: 14; y: 38; width: parent.width - 28; height: 62; count: 40; past: Sys.upPast; peak: wire.peak; ink: Theme.tone("volume"); filled: false }
    }
    Card {
        width: root.inner; height: Sys.disks.length * 40 + 14
        visible: Sys.disks.length > 0
        Column {
            x: 14; y: 7; width: parent.width - 28
            Repeater {
                model: Sys.disks
                Item {
                    required property var modelData
                    readonly property real part: 1 - modelData.free / modelData.size
                    width: parent.width; height: 40
                    Txt { y: 5; text: modelData.at === "/" ? "System" : modelData.at; width: Math.min(implicitWidth, 200) }
                    Txt { y: 5; anchors.right: parent.right; text: L.bytes(modelData.free) + " free of " + L.bytes(modelData.size); soft: true; size: 12.5 }
                    Rail { y: 27; width: parent.width; value: parent.part; ink: Theme.load(parent.part, Theme.tone("disk")) }
                }
            }
        }
    }
    Card {
        width: root.inner; height: 5 * 28 + 38
        Txt { x: 14; y: 10; text: "Busiest"; soft: true; size: 12 }
        Column {
            id: list
            x: 14; y: 30; width: parent.width - 28
            Repeater {
                model: root.busiest
                Item {
                    required property var modelData
                    width: list.width; height: 28
                    Txt { text: modelData.name; height: parent.height; width: 130 }
                    Rail { x: 140; width: parent.width - x - 136; implicitHeight: 5; value: modelData.mem / Sys.memTotal; ink: Theme.tone("memory"); anchors.verticalCenter: parent.verticalCenter }
                    Txt { text: Math.round(modelData.cpu) + "%"; soft: true; size: 12.5; height: parent.height; anchors { right: parent.right; rightMargin: 74 } }
                    Txt { text: L.bytes(modelData.mem); size: 12.5; font.weight: 500; height: parent.height; anchors.right: parent.right }
                }
            }
        }
    }
}
