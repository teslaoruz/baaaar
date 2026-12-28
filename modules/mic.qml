import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    shown: !!Sys.source
    panel: "quick"; page: "sound"; tip: "Microphone" + (Sys.micMuted ? ", off" : ""); pad: Math.max(6, bar.b.padding - 2)
    onWheel: step => Sys.setMic(Sys.micVolume + step * 0.05)
    onClicked: b => { if (b === Qt.MiddleButton) Sys.muteMic() }
    Glyph { name: Sys.micMuted ? "mic_off" : "mic"; size: 18; ink: root.ink; dull: Sys.micMuted; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open; Slide { implicitWidth: 80; ink: root.ink; label: "Microphone"; value: Sys.micMuted ? 0 : Sys.micVolume; onMoved: v => Sys.setMic(v); anchors.verticalCenter: parent.verticalCenter } }
    Txt { visible: root.o.percent; text: L.percent(Sys.micMuted ? 0 : Sys.micVolume); like: "88%"; anchors.verticalCenter: parent.verticalCenter }
}
