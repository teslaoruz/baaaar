pragma Singleton
// Windows, workspaces and keyboard layouts. niri, Hyprland, Sway and others announce the first two through
// the same Wayland protocols; KDE has a helper. Only what no protocol covers asks a particular compositor.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.WindowManager
import "logic.js" as L

Singleton {
    id: root
    // The desktop's name goes first: the socket variables of an earlier session can still be in systemd's environment.
    readonly property string desktop: Quickshell.env("XDG_CURRENT_DESKTOP") ?? ""
    readonly property bool named: /niri|hypr|kde/i.test(desktop)
    readonly property bool niri: named ? /niri/i.test(desktop) : !!Quickshell.env("NIRI_SOCKET")
    readonly property bool hypr: named ? /hypr/i.test(desktop) : !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    readonly property bool kde: /kde/i.test(desktop)
    property var kdeState: ({ windows: [], spaces: [] })

    /// [{ app, title, on, urgent, screens, of }]
    readonly property var windows: kde ? kdeState.windows.map(w => Object.assign({ of: w.id }, w))
        : ToplevelManager.toplevels.values.map(t => ({ of: t, app: t.appId, title: t.title, on: t.activated, urgent: root.calls(t), screens: t.screens.map(s => s.name) }))
    readonly property var focused: windows.find(w => w.on) ?? null
    /// [{ name, on, used, urgent, screens, of }]
    readonly property var spaces: kde ? kdeState.spaces.map(s => Object.assign({ of: s.id, screens: [], urgent: false }, s))
        : WindowManager.windowsets.filter(w => w.shouldDisplay).sort(root.order).map(w => ({ of: w, name: w.name, on: w.active, used: root.used(w), urgent: w.urgent, screens: w.projection?.screens.map(s => s.name) ?? [] }))
    property var niriSpaces: ({})   // "output:name" -> has windows
    property var niriUrgent: []     // app ids

    property var layouts: []
    property int layout: 0
    readonly property string keys: {
        const own = Config.c.mod.keyboard.labels.split(/[\s,]+/)[layout]
        if (own) return own
        const n = layouts[layout] ?? ""
        const m = /\(([^)]{2,3})\)/.exec(n)
        return (m ? m[1] : n.slice(0, 2)).toUpperCase()
    }

    function calls(t) { return hypr ? Hyprland.toplevels.values.some(h => h.wayland === t && h.urgent) : niriUrgent.includes(t.appId) }
    /// By the place the compositor gives them; it announces them in the order they were made.
    function order(a, b) {
        for (let i = 0; i < Math.min(a.coordinates.length, b.coordinates.length); i++) if (a.coordinates[i] !== b.coordinates[i]) return a.coordinates[i] - b.coordinates[i]
        return a.name.localeCompare(b.name, undefined, { numeric: true })
    }
    function used(w) {
        if (hypr) return (Hyprland.workspaces.values.find(h => h.name === w.name)?.toplevels.values.length ?? 1) > 0
        return niriSpaces[(w.projection?.screens[0]?.name ?? "") + ":" + w.name] ?? true
    }

    property var niriApps: ({})     // "output:name" -> app ids
    /// The apps on a workspace; KDE's helper does not say.
    function appsOn(w) {
        if (hypr) return [...new Set(Hyprland.workspaces.values.find(h => h.name === w.name)?.toplevels.values.map(t => t.wayland?.appId).filter(a => a) ?? [])]
        return niriApps[(w.screens[0] ?? "") + ":" + w.name] ?? []
    }

    function activate(w) { kde ? tell("activate", w.of) : w.of.activate() }
    function close(w) { kde ? tell("close", w.of) : w.of.close() }
    function go(s) {
        if (kde) tell("desktop", s.of)
        // Hyprland announces workspaces but does not switch them this way.
        else if (hypr) sh(`hyprctl dispatch 'hl.dsp.focus({ workspace = "${s.name}" })' | grep -qx ok || hyprctl dispatch workspace '${s.name}'`)
        else s.of.activate()
    }
    function nextLayout() {
        if (niri) Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"])
        else if (hypr) Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
        else if (kde) Quickshell.execDetached(["busctl", "--user", "call", "org.kde.keyboard", "/Layouts", "org.kde.KeyboardLayouts", "switchToNextLayout"])
    }
    function logOut() {
        if (niri) Quickshell.execDetached(["niri", "msg", "action", "quit", "-s"])
        else if (hypr) sh("hyprctl dispatch 'hl.dsp.exit()' | grep -qx ok || hyprctl dispatch exit")
        else if (kde) Quickshell.execDetached(["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", "logout"])
        else sh('loginctl terminate-session "$XDG_SESSION_ID"')
    }
    function sh(line) { Quickshell.execDetached(["sh", "-c", line]) }
    function tell(what, id) { helper.write(what + " " + id + "\n") }

    Process {
        id: helper
        running: root.kde
        stdinEnabled: true
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("core/kde.py")]
        stdout: SplitParser { onRead: line => { try { root.kdeState = JSON.parse(line) } catch (e) { console.warn("kde.py:", e.message) } } }
    }
    Process {
        running: root.niri
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser { onRead: line => niriEvents.read(JSON.parse(line)) }
    }
    QtObject {
        id: niriEvents
        property var wins: ({})
        property var spaces: []
        function read(e) {
            if (e.KeyboardLayoutsChanged) { root.layouts = e.KeyboardLayoutsChanged.keyboard_layouts.names; root.layout = e.KeyboardLayoutsChanged.keyboard_layouts.current_idx; return }
            if (e.KeyboardLayoutSwitched) { root.layout = e.KeyboardLayoutSwitched.idx; return }
            if (e.WorkspacesChanged) spaces = e.WorkspacesChanged.workspaces
            else if (e.WindowsChanged) { wins = {}; e.WindowsChanged.windows.forEach(w => wins[w.id] = w) }
            else if (e.WindowOpenedOrChanged) wins[e.WindowOpenedOrChanged.window.id] = e.WindowOpenedOrChanged.window
            else if (e.WindowClosed) delete wins[e.WindowClosed.id]
            else if (e.WindowUrgencyChanged && wins[e.WindowUrgencyChanged.id]) wins[e.WindowUrgencyChanged.id].is_urgent = e.WindowUrgencyChanged.urgent
            else return
            const all = Object.values(wins), used = {}
            spaces.forEach(s => used[s.output + ":" + (s.name ?? s.idx)] = all.some(w => w.workspace_id === s.id))
            const apps = {}
            spaces.forEach(s => apps[s.output + ":" + (s.name ?? s.idx)] = [...new Set(all.filter(w => w.workspace_id === s.id).map(w => w.app_id))])
            if (JSON.stringify(apps) !== JSON.stringify(root.niriApps)) root.niriApps = apps
            if (JSON.stringify(used) !== JSON.stringify(root.niriSpaces)) root.niriSpaces = used
            const urgent = all.filter(w => w.is_urgent).map(w => w.app_id)
            if (urgent.join() !== root.niriUrgent.join()) root.niriUrgent = urgent
        }
    }
    Connections {
        target: root.hypr ? Hyprland : null
        function onRawEvent(e) { if (e.name === "activelayout") hyprKeys.running = true }
    }
    Process {
        id: hyprKeys
        running: root.hypr
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const k = JSON.parse(text).keyboards.find(k => k.main) ?? { layout: "", active_keymap: "" }
                root.layouts = k.layout.split(",").map((_, i) => i === (k.active_layout_index ?? 0) ? k.active_keymap : "?")
                root.layout = k.active_layout_index ?? 0
            }
        }
    }
}
