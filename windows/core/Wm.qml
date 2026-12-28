pragma Singleton
// Wm.qml for Windows: the open windows, the keyboard and the session. The same names as core/Wm.qml.
import QtQuick
import Quickshell
import "logic.js" as L

Singleton {
    id: root
    readonly property string desktop: "Windows"
    readonly property bool niri: false
    readonly property bool hypr: false
    readonly property bool kde: false
    /// [{ app, title, on, urgent, screens, of }]
    readonly property var windows: Windows.all
    readonly property var focused: windows.find(w => w.on) ?? null
    readonly property var spaces: []      // shortcut: no virtual desktops, Windows has no documented way to list them; add when there is a stable one
    readonly property var layouts: Windows.layouts
    readonly property int layout: Windows.layout
    readonly property string keys: Config.c.mod.keyboard.labels.split(/[\s,]+/)[layout] || (layouts[layout] ?? "").slice(0, 2).toUpperCase()

    function appsOn(w) { return [] }
    function activate(w) { Windows.activate(w.of) }
    function close(w) { Windows.close(w.of) }
    function go(s) {}
    function nextLayout() { Windows.nextLayout() }
    function logOut() { Windows.session("logout") }
    /// The lines Acts.qml sends when the user presses Lock, Sleep and so on; anything else is a command of the user's own.
    readonly property var known: ({ "loginctl lock-session": "lock", "systemctl suspend": "sleep", "systemctl hibernate": "hibernate", "systemctl reboot": "restart", "systemctl poweroff": "off" })
    function sh(line) { known[line] ? Windows.session(known[line]) : Windows.line(line) }
}
