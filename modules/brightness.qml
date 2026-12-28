import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    shown: !!Sys.light
    panel: "quick"; tip: "Brightness"
    onWheel: step => Sys.setBrightness(Sys.brightness + step * 0.05)
    Glyph { name: Sys.brightness > 0.6 ? "brightness_high" : Sys.brightness > 0.25 ? "brightness_medium" : "brightness_low"; size: 18; ink: root.ink; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open; Slide { implicitWidth: 92; ink: root.ink; label: "Brightness"; value: Sys.brightness; onMoved: v => Sys.setBrightness(v); anchors.verticalCenter: parent.verticalCenter } }
    Txt { visible: root.o.percent; text: L.percent(Sys.brightness); like: "88%"; anchors.verticalCenter: parent.verticalCenter }
}
