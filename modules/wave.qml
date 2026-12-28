import qs.core
import qs.ui

Mod {
    id: root
    shown: Sys.wave.length > 0 || o.idle
    panel: "home"
    Wave { bars: root.o.bars; ink: root.ink; thick: 3; spacing: Math.max(1, (root.o.width - bars * 3) / Math.max(1, bars - 1)); height: 20; anchors.verticalCenter: parent.verticalCenter }
}
