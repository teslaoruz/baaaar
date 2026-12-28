import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 440; spacing: 12
    readonly property var w: Sys.weather
    readonly property var now: w?.current ?? null
    readonly property var sky: now ? L.sky(now.weather_code, now.is_day) : ["cloud_off", Sys.weatherNote || "Asking…"]
    readonly property int hour: w ? Math.max(0, w.hourly.time.findIndex(t => t >= new Date(Sys.minute.getTime() + w.utc_offset_seconds * 1000).toISOString().slice(0, 13))) : 0
    readonly property real low: w ? Math.min(...w.daily.temperature_2m_min) : 0
    readonly property real high: w ? Math.max(...w.daily.temperature_2m_max) : 1

    Hero {
        id: hero
        kind: Theme.k.hero === "plain" ? "plain" : "sky"
        height: 172
        Txt { y: 4; text: Config.state.town?.name ?? Sys.town; size: 16; color: hero.ink }
        Btn { anchors { right: parent.right; rightMargin: -4 } icon: "edit_location_alt"; label: "Another town"; ink: hero.ink; onClicked: root.bar.show("settings", root.bar.origin, "weather") }
        Txt { visible: !!root.now; x: -3; anchors { bottom: parent.bottom; bottomMargin: 26 } text: Math.round(root.now?.temperature_2m ?? 0) + "°"; size: 66; font.weight: 500; color: hero.ink }
        Txt { anchors { bottom: parent.bottom; bottomMargin: 12 } text: root.sky[1] + (root.now ? ", feels like " + Math.round(root.now.apparent_temperature) + "°" : ""); size: 14; font.weight: 500; color: hero.dim }
        Txt { visible: !!root.w; anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 12 } text: root.w ? Math.round(root.w.daily.temperature_2m_min[0]) + "°  to  " + Math.round(root.w.daily.temperature_2m_max[0]) + "°" : ""; size: 14; color: hero.dim }
    }
    Grid {
        visible: !!root.now
        columns: 3; spacing: 8
        Repeater {
            model: !root.now ? [] : [
                ["air", "Wind", Math.round(root.now.wind_speed_10m) + " km/h"], ["water_drop", "Humidity", root.now.relative_humidity_2m + "%"], ["umbrella", "Rain today", (root.w.daily.precipitation_probability_max?.[0] ?? 0) + "%"],
                ["wb_twilight", "Sunrise", root.w.daily.sunrise?.[0].slice(11) ?? ""], ["nights_stay", "Sunset", root.w.daily.sunset?.[0].slice(11) ?? ""], ["light_mode", "UV index", Math.round(root.w.daily.uv_index_max?.[0] ?? 0)]
            ]
            Card {
                required property var modelData
                width: (root.inner - 16) / 3; height: 56
                Icon { x: 12; name: modelData[0]; size: 20; color: Theme.tone("weather"); anchors.verticalCenter: parent.verticalCenter }
                Column { x: 41; anchors.verticalCenter: parent.verticalCenter; Txt { text: modelData[1]; soft: true; size: 11.5 } Txt { text: modelData[2] } }
            }
        }
    }
    Card {
        id: hours
        readonly property var h: root.w?.hourly
        readonly property var next: h ? h.temperature_2m.slice(root.hour, root.hour + 13) : [0, 1]
        readonly property real lo: Math.min(...next)
        readonly property real one: (root.inner - 16) / 7
        readonly property bool wet: (h?.precipitation_probability ?? []).slice(root.hour, root.hour + 13).some(p => p > 4)
        visible: !!root.w; width: root.inner; height: wet ? 128 : 110
        // The line runs through the middle of each hour below it.
        Graph { x: 8 + hours.one / 2; y: 34; width: hours.one * 6; height: 22; count: 13; past: hours.next.map(t => t - hours.lo + 0.4); peak: Math.max(3, Math.max(...hours.next) - hours.lo + 0.8); ink: Theme.tone("weather") }
        Row {
            x: 8; y: 10
            Repeater {
                model: root.w ? 7 : 0
                Item {
                    required property int index
                    readonly property int i: root.hour + index * 2
                    width: hours.one; height: 108
                    Txt { text: Math.round(hours.h.temperature_2m[i]) + "°"; size: 13.5; anchors.horizontalCenter: parent.horizontalCenter }
                    Icon { y: 52; name: L.sky(hours.h.weather_code[i], hours.h.is_day[i])[0]; size: 20; color: Theme.dim; anchors.horizontalCenter: parent.horizontalCenter }
                    Txt { visible: hours.wet; y: 74; text: hours.h.precipitation_probability[i] > 4 ? hours.h.precipitation_probability[i] + "%" : " "; size: 11.5; color: Theme.tone("network"); anchors.horizontalCenter: parent.horizontalCenter }
                    Txt { y: hours.wet ? 92 : 75; text: index ? (hours.h.time[i] ?? "").slice(11) : "Now"; soft: true; size: 11.5; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
        }
    }
    Column {
        width: root.inner; spacing: 2
        Repeater {
            model: root.w?.daily.time.length ?? 0
            Item {
                required property int index
                readonly property var d: root.w.daily
                readonly property real span: Math.max(1, root.high - root.low)
                width: root.inner; height: 30
                Txt { height: 30; text: index ? Qt.formatDate(new Date(d.time[index] + "T12:00"), "dddd") : "Today" }
                Icon { x: 118; height: 30; name: L.sky(d.weather_code[index], 1)[0]; color: Theme.dim }
                Txt { x: 150; width: 34; height: 30; horizontalAlignment: Text.AlignRight; text: Math.round(d.temperature_2m_min[index]) + "°"; soft: true }
                Rail { x: 206; width: root.inner - 206 - 44; anchors.verticalCenter: parent.verticalCenter; start: (d.temperature_2m_min[index] - root.low) / span; value: (d.temperature_2m_max[index] - d.temperature_2m_min[index]) / span; ink: Theme.tone("weather") }
                Txt { anchors.right: parent.right; height: 30; text: Math.round(d.temperature_2m_max[index]) + "°" }
            }
        }
    }
    Txt { visible: !!root.w; text: "From open-meteo.com"; soft: true; size: 11.5 }
}
