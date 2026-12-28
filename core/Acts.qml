pragma Singleton
// Everything that is one press: buttons on the bar, tiles in quick settings, actions in the launcher and `bar act <name>`.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "logic.js" as L

Singleton {
    id: root
    readonly property int power: PowerProfiles.profile
    readonly property bool linux: Wm.desktop !== "Windows"      // shortcut: what only works there is hidden; add it to windows/win.py to show it
    readonly property var all: ({
        control: { icon: "tune", title: "Quick settings", panel: "quick" },
        settings: { icon: "settings", title: "Settings", panel: "settings" },
        clipboard: { icon: "content_paste", title: "Clipboard", can: root.linux, panel: "clipboard" },
        capture: { icon: Tools.recording ? "stop_circle" : "screenshot_region", title: "Capture", can: root.linux, panel: "capture", on: Tools.recording },
        wallpaper: { icon: "wallpaper", title: "Wallpaper", panel: "wallpaper" },
        shelf: { icon: "inventory_2", title: "Shelf", panel: "shelf" },
        companion: { icon: "motion_photos_on", title: Companion.name, panel: "companion" },
        look: { icon: "center_focus_strong", title: "Ask about it", can: Companion.clever && !!Tools.has.grim && !!Tools.has.slurp || Companion.clever && Wm.kde, away: true, run: b => Companion.look(b) },
        emoji: { icon: "mood", title: "Emoji", panel: "launcher", arg: ":" },
        dark: { icon: Theme.dark ? "dark_mode" : "light_mode", title: "Dark", on: Theme.dark, run: () => root.flip() },
        awake: { icon: "coffee", title: "Stay awake", on: Sys.awake, run: () => Sys.awake = !Sys.awake },
        night: { icon: "nightlight", title: "Night light", on: Tools.night, can: !!Tools.warm, run: () => Tools.night = !Tools.night },
        quiet: { icon: Sys.quiet ? "notifications_off" : "notifications", title: "Quiet", on: Sys.quiet, can: Sys.serving, run: () => Sys.quiet = !Sys.quiet },
        mute: { icon: Sys.micMuted ? "mic_off" : "mic", title: "Mic off", on: Sys.micMuted, can: !!Sys.source, run: () => Sys.muteMic() },
        focus: { icon: "adjust", title: "Focus 25", on: !!Sys.timer?.focus, run: () => Sys.timer ? Sys.timer = null : Sys.startTimer(1500, true) },
        region: { icon: "screenshot_region", title: "Capture area", can: Tools.shoots, away: true, run: () => Tools.shoot("region") },
        screen: { icon: "screenshot_monitor", title: "Capture screen", can: Tools.shoots, away: true, run: () => Tools.shoot("screen") },
        window: { icon: "select_window", title: "Capture window", can: Tools.shoots, away: true, run: () => Tools.shoot("window") },
        edit: { icon: "draw", title: "Capture and draw", can: Tools.shoots && !!(Tools.has.satty || Tools.has.swappy), away: true, run: () => Tools.shoot("edit") },
        words: { icon: "document_scanner", title: "Copy text", can: Tools.shoots && !!Tools.has.tesseract, away: true, run: () => Tools.shoot("words") },
        record: { icon: Tools.recording ? "stop_circle" : "radio_button_checked", title: Tools.recording ? "Stop" : "Record", on: Tools.recording, can: !!(Tools.has["gpu-screen-recorder"] || Tools.has["wf-recorder"]), away: true, run: () => Tools.record() },
        pick: { icon: "colorize", title: "Pick colour", can: root.linux, away: true, run: () => Tools.pick() },
        shuffle: { icon: "shuffle", title: "Other wallpaper", run: () => Tools.shuffle() },
        profile: { icon: root.power === PowerProfile.Performance ? "bolt" : root.power === PowerProfile.PowerSaver ? "eco" : "speed", title: root.power === PowerProfile.Performance ? "Fast" : root.power === PowerProfile.PowerSaver ? "Saving" : "Balanced", on: root.power !== PowerProfile.Balanced, run: () => root.next() },
        lock: { icon: "lock", title: "Lock", away: true, run: () => Wm.sh(Config.c.services.lock) },
        sleep: { icon: "bedtime", title: "Sleep", away: true, run: () => Wm.sh("systemctl suspend") },
        // `sure`: asks first.
        hibernate: { icon: "ac_unit", title: "Hibernate", sure: true, can: root.hibernates, run: () => Wm.sh("systemctl hibernate") },
        logout: { icon: "logout", title: "Log out", sure: true, run: () => Wm.logOut() },
        restart: { icon: "restart_alt", title: "Restart", sure: true, run: () => Wm.sh("systemctl reboot") },
        off: { icon: "power_settings_new", title: "Shut down", sure: true, run: () => Wm.sh("systemctl poweroff") }
    })
    property bool hibernates: false
    Process { running: true; command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]; stdout: StdioCollector { onStreamFinished: root.hibernates = /yes|challenge/.test(text) } }
    /// The power options the user wants to see.
    readonly property var powers: Config.c.power.items.filter(n => all[n] && all[n].can !== false)
    function next() { PowerProfiles.profile = power === PowerProfile.PowerSaver ? PowerProfile.Balanced : power === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver }
    /// With the theme on "auto" the whole desktop changes, and the bar with it.
    function flip() {
        const to = Theme.dark ? "light" : "dark"
        if (Config.c.look.theme !== "auto") return Config.set("look.theme", to)
        Wm.sh(`pgrep -x noctalia >/dev/null && noctalia msg theme-mode-set ${to} || { gsettings set org.gnome.desktop.interface color-scheme prefer-${to}; case $XDG_CURRENT_DESKTOP in *KDE*) plasma-apply-colorscheme Breeze${to === "dark" ? "Dark" : "Light"} ;; esac; }`)
    }
    /// Does `name` from `bar`; `from` is the island its panel should grow out of.
    function go(name, bar, from) {
        const a = all[name]
        if (!a || a.can === false) return
        Tools.screen = bar.modelData.name
        if (a.panel) return bar.show(a.panel, from ?? bar.origin, a.arg)
        if (a.sure) return bar.show("session", from ?? bar.origin, name)      // there the next press does it
        if (a.away) bar.close()
        a.run(bar)
    }
    /// What the user put on a click: a command, "panel:<name>", "panel:quick:wifi" or "do:<action>".
    function gesture(what, bar, from) {
        if (what.startsWith("panel:")) { const [, panel, arg] = /^panel:([a-z]+):?(.*)$/.exec(what) ?? []; if (panel) bar.toggle(panel, from, arg) }
        else if (what.startsWith("do:")) go(what.slice(3), bar, from)
        else Wm.sh(what)
    }
}
