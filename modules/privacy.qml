import QtQuick
import qs.core
import qs.ui

Mod {
    id: root
    shown: Sys.listening.length > 0
    panel: "quick"; page: "sound"; pad: Math.max(6, bar.b.padding - 2)
    tip: Sys.listening.map(n => n.properties?.["application.name"] || n.name).join(", ") + " can hear you"
    onClicked: b => { if (b === Qt.MiddleButton) Sys.muteMic() }
    Glyph { name: Sys.micMuted ? "mic_off" : "mic"; size: 18; ink: root.ink; dull: Sys.micMuted; anchors.verticalCenter: parent.verticalCenter }
}
