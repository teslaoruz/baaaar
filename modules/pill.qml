// The island that shows what matters now.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    grow: 0
    shown: now !== "idle" || o.idle !== "none"
    panel: ["claude", "record"].includes(now) ? "" : "home"
    tip: now === "music" ? Sys.title + (Sys.artist ? "  ·  " + Sys.artist : "") : ""
    // Between two songs and in a short pause it stays, or the whole bar would close and open again.
    property bool heard: false
    readonly property bool plays: Sys.playing
    onPlaysChanged: if (plays) heard = true
    Component.onCompleted: heard = plays
    Timer { running: root.heard && !root.plays; interval: Sys.player ? 10000 : 2000; onTriggered: root.heard = false }
    readonly property string now: Tools.recording ? "record" : !Companion.here && Agents.gist?.tone === "warn" ? "claude" : Sys.timer ? "timer" : heard ? "music" : "idle"

    onNowChanged: show.restart()
    NumberAnimation { id: show; target: face; property: "opacity"; from: 0; to: 1; duration: Config.c.motion.on ? 220 : 0 }
    onClicked: b => {
        if (now === "record") return Tools.record()
        if (now === "claude" && b === Qt.LeftButton) Agents.show(Agents.sessions[0])
        else if (now === "music" && b === Qt.MiddleButton) Sys.player.togglePlaying()
    }
    onWheel: step => { if (now === "music") step > 0 ? Sys.player.next() : Sys.player.previous(); else Sys.setVolume(Sys.volume + step * 0.05) }

    Loader {
        id: face
        height: parent.height
        sourceComponent: ({ record: record, claude: claude, timer: timer, music: music, idle: idle })[root.now]
    }

    Component { id: idle; Row {
        height: parent?.height ?? 0; spacing: 9
        Rectangle { visible: root.o.idle === "dot"; width: 6; height: 6; radius: 3; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: root.o.idle !== "dot"; text: root.o.idle === "clock" ? Qt.formatDateTime(Sys.minute, "dddd  HH:mm") : L.greeting(Sys.minute.getHours(), Sys.name); size: 13.5; anchors.verticalCenter: parent.verticalCenter }
    } }
    Component { id: music; Row {
        height: parent?.height ?? 0; spacing: 10
        Cover { width: Math.min(32, root.bar.b.height - 8); height: width; anchors.verticalCenter: parent.verticalCenter }
        Column {
            // One width for every song and every line: the bar is only as wide as what is on it, so a longer word would move all of it.
            width: root.o.width; anchors.verticalCenter: parent.verticalCenter; spacing: -1
            Txt { text: Sys.title; width: parent.width }
            Sung { visible: !!Sys.line; size: 11.5; most: parent.width; ink: Sys.tint }
            Txt { visible: !Sys.line; text: Sys.artist; soft: true; size: 11.5; width: parent.width }
        }
        Wave { visible: root.o.wave && !!Tools.has.cava; bars: 5; ink: Config.c.colors.pill || Sys.tint; height: 20; anchors.verticalCenter: parent.verticalCenter }
    } }
    Component { id: timer; Row {
        height: parent?.height ?? 0; spacing: 9
        Ring { value: Sys.left / (Sys.timer?.total ?? 1); ink: root.ink; thick: 3; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: L.countdown(Math.ceil(Sys.left)); like: L.countdown(Sys.timer?.total ?? 0); size: 15; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: Sys.timer?.left !== undefined ? "Paused" : Sys.timer?.focus ? "Focus" : Sys.timer?.rest ? "Break" : "Timer"; soft: true; size: 12.5; anchors.verticalCenter: parent.verticalCenter }
        Btn { icon: Sys.timer?.left !== undefined ? "play_arrow" : "pause"; label: "Pause or go on"; implicitWidth: 28; implicitHeight: 28; anchors.verticalCenter: parent.verticalCenter; onClicked: Sys.pauseTimer() }
    } }
    Component { id: record; Row {
        height: parent?.height ?? 0; spacing: 10
        Rectangle { width: 11; height: 11; radius: 5.5; color: Theme.bad; anchors.verticalCenter: parent.verticalCenter; }
        Txt { text: L.countdown((Sys.now.getTime() - Tools.since) / 1000); like: "00:00"; size: 15; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: "Click to stop"; soft: true; size: 12.5; anchors.verticalCenter: parent.verticalCenter }
    } }
    Component { id: claude; Row {
        height: parent?.height ?? 0; spacing: 10
        Rectangle { width: 6; height: 6; radius: 3; color: Theme.warn; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: Agents.gist?.title ?? ""; width: Math.min(implicitWidth, 260); anchors.verticalCenter: parent.verticalCenter }
    } }
}
