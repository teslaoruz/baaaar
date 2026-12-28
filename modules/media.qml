import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    readonly property var p: Sys.player
    shown: !!p || !o.hide
    panel: "home"; tip: p ? Sys.title + (Sys.artist ? "  ·  " + Sys.artist : "") : "No music"
    pad: 6; spacing: 8
    onClicked: b => { if (b === Qt.MiddleButton) p?.togglePlaying() }
    onWheel: step => step > 0 ? p?.next() : p?.previous()
    // The ring around the cover is how far the song is.
    Item {
        width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter
        Ring { anchors.fill: parent; thick: 2; ink: Sys.tint; value: root.p?.lengthSupported && root.p.length > 0 ? root.p.position / root.p.length : 0 }
        Cover { anchors { fill: parent; margins: 3.5 } radius: 11 }
    }
    Txt { visible: root.o.title && !!root.p; text: Sys.title; width: root.o.width; anchors.verticalCenter: parent.verticalCenter }
    Reveal {
        open: root.open && !!root.p; spacing: 0
        Btn { icon: "skip_previous"; label: "Previous"; implicitWidth: 28; implicitHeight: 28; anchors.verticalCenter: parent.verticalCenter; onClicked: root.p.previous() }
        Btn { icon: Sys.playing ? "pause" : "play_arrow"; label: "Play or pause"; implicitWidth: 28; implicitHeight: 28; anchors.verticalCenter: parent.verticalCenter; onClicked: root.p.togglePlaying() }
        Btn { icon: "skip_next"; label: "Next"; implicitWidth: 28; implicitHeight: 28; anchors.verticalCenter: parent.verticalCenter; onClicked: root.p.next() }
    }
    Timer { interval: 2000; repeat: true; running: Sys.playing; onTriggered: root.p?.positionChanged() }
}
