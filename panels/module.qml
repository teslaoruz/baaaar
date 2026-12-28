// The menu of a thing on the bar; `bar.arg` is its name.
import QtQuick
import qs.core
import qs.ui
import "../core/logic.js" as L

Panel {
    id: root
    wide: 316; spacing: 1; pad: 10
    readonly property string name: bar.arg
    readonly property var zones: ["left", "center", "right"]
    readonly property string zone: zones.find(z => Config.c.bar[z].includes(name)) ?? ""
    readonly property int at: zone ? Config.c.bar[zone].indexOf(name) : -1
    readonly property var acts: ({
        volume: [["Sound output", "speaker", "panel:quick:sound"], [Sys.muted ? "Sound on" : "Sound off", "volume_off", () => Sys.mute()]], mic: [[Sys.micMuted ? "Microphone on" : "Microphone off", "mic_off", "do:mute"]],
        network: [["Choose a network", "wifi", "panel:quick:wifi"]], bluetooth: [["Choose a device", "bluetooth", "panel:quick:bluetooth"]], battery: [["Next power profile", "speed", "do:profile"]], status: [["Networks", "wifi", "panel:quick:wifi"], ["Sound", "volume_up", "panel:quick:sound"]],
        notifications: [[Sys.quiet ? "Quiet off" : "Quiet on", "notifications_off", "do:quiet"], ["Clear all", "clear_all", () => [...Sys.notes].forEach(n => n.dismiss())]], capture: [["Capture area", "screenshot_region", "do:region"], ["Capture screen", "screenshot_monitor", "do:screen"]],
        shelf: [["Paste onto it", "content_paste", () => Shelf.paste()], ["Clear it", "playlist_remove", () => Shelf.drop(Shelf.items.map(i => i.id))]],
        companion: [["Ask about the screen", "center_focus_strong", "do:look"], ["New conversation", "edit_square", () => Companion.forget()]].concat(Agents.found.length ? [[Agents.apart.length ? "Connect coding agents" : "Disconnect coding agents", "hub", () => Agents.apart.length ? Config.keep("unlinked", false) || bar.show("companion", bar.origin) : Agents.link(false)]] : []),
        media: [["Next", "skip_next", () => Sys.player?.next()], ["Previous", "skip_previous", () => Sys.player?.previous()]], clipboard: [["Forget all", "clear_all", () => Tools.forget()]], wallpaper: [["Other wallpaper", "shuffle", "do:shuffle"]],
        clock: [["Calendar", "calendar_month", "panel:home"], ["Focus 25", "adjust", "do:focus"]], weather: [["Forecast", "partly_cloudy_day", "panel:weather"]]
    })[name] ?? []
    function put(list, z) { const next = {}; for (const k of zones) next[k] = Config.c.bar[k].filter(n => n !== name); if (z) next[z] = list(next[z]); Config.change(L.merge(Config.own, { bar: next })) }
    function shift(by) { const to = at + by, l = Config.c.bar[zone]; if (to >= 0 && to < l.length) put(r => { r.splice(to, 0, name); return r }, zone); else if (zones[zones.indexOf(zone) + by]) put(r => by > 0 ? [name].concat(r) : r.concat(name), zones[zones.indexOf(zone) + by]) }

    MenuHead { title: L.MODULES[root.name] ?? root.name.replace("custom:", ""); sub: ({ left: "On the left", center: "In the middle", right: "On the right" })[root.zone] ?? ""; Glyph { badge: "soft"; size: 32; name: L.ICONS[root.name] ?? "extension"; ink: Theme.tone(root.name) } }
    MenuGap {}
    Repeater { model: root.acts; MenuLine { required property var modelData; text: modelData[0]; icon: modelData[1]; onClicked: { const run = modelData[2], bar = root.bar, from = bar.origin; if (typeof run === "string") { if (run.startsWith("do:")) bar.close(); Acts.gesture(run, bar, from) } else { bar.close(); run() } } } }
    MenuGap { visible: root.acts.length > 0 }
    MenuLine { icon: "tune"; text: "Change how it looks"; onClicked: root.bar.show("settings", root.bar.origin, root.name) }
    MenuLine { icon: "arrow_back"; text: "Move left"; can: root.at > 0 || root.zone !== "left"; onClicked: root.shift(-1) }
    MenuLine { icon: "arrow_forward"; text: "Move right"; can: root.zone !== "right" || root.at < Config.c.bar.right.length - 1; onClicked: root.shift(1) }
    MenuLine {
        readonly property bool in_: Config.c.bar.tucked.includes(root.name)
        visible: root.name !== "more" && root.name !== "pill"
        icon: in_ ? "push_pin" : "chevron_left"; text: in_ ? "Always show" : "Tuck behind the arrow"
        onClicked: {
            const next = { tucked: Config.c.bar.tucked.filter(n => n !== root.name).concat(in_ ? [] : root.name) }
            if (!in_ && !root.zones.some(z => Config.c.bar[z].includes("more"))) next.right = ["more"].concat(Config.c.bar.right)
            Config.change(L.merge(Config.own, { bar: next })); root.bar.close()
        }
    }
    MenuLine { icon: "visibility_off"; text: "Take off the bar"; onClicked: { root.put(null, ""); root.bar.close() } }
    MenuGap {}
    MenuLine { icon: "view_week"; text: "Arrange the bar"; onClicked: root.bar.show("settings", root.bar.origin, "Layout") }
    MenuLine { icon: "auto_awesome"; text: "Presets"; onClicked: root.bar.show("settings", root.bar.origin, "Presets") }
    MenuLine { icon: "settings"; text: "All settings"; onClicked: root.bar.show("settings", root.bar.origin, "Style") }
}
