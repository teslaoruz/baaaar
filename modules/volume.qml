import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    panel: "quick"; page: "sound"; tip: (Sys.sink?.description || "Sound") + (Sys.muted ? ", off" : "")
    onWheel: step => Sys.setVolume(Sys.volume + step * 0.05)
    onClicked: b => { if (b === Qt.MiddleButton) Sys.mute() }
    Glyph { name: Sys.volumeIcon; size: 18; ink: root.ink; dull: Sys.muted; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open; Slide { implicitWidth: 92; ink: root.ink; label: "Volume"; value: Sys.muted ? 0 : Sys.volume; onMoved: v => Sys.setVolume(v); anchors.verticalCenter: parent.verticalCenter } }
    Txt { visible: root.o.percent; text: L.percent(Sys.muted ? 0 : Sys.volume); like: "88%"; anchors.verticalCenter: parent.verticalCenter }
}
