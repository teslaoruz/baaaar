import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Mod {
    id: root
    readonly property var now: Sys.weather?.current ?? null
    readonly property var sky: now ? L.sky(now.weather_code, now.is_day) : ["cloud_off", Sys.town ? Sys.weatherNote || "Asking…" : "Set a town"]
    panel: Sys.town ? "weather" : "settings"; page: Sys.town ? "" : "weather"
    tip: now ? sky[1] + ", feels like " + Math.round(now.apparent_temperature) + "°" : sky[1]
    Glyph { name: root.sky[0]; size: 18; ink: root.ink; dull: !root.now; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !!root.now; text: Math.round(root.now?.temperature_2m ?? 0) + "°"; anchors.verticalCenter: parent.verticalCenter }
    Reveal { open: root.open || root.o.words || !root.now; Txt { text: root.sky[1]; soft: true; size: 12.5; anchors.verticalCenter: parent.verticalCenter } }
}
