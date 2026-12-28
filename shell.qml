//@ pragma Env QV4_FORCE_INTERPRETER=1
//@ pragma AppId baaaar
//@ pragma Env QSG_ATLAS_WIDTH=512
//@ pragma Env QSG_ATLAS_HEIGHT=512
//@ pragma Env GALLIUM_THREAD=0
//@ pragma Env mesa_glthread=false
//@ if isEnvSet("BAAAAR_MESA")
//@ pragma Env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
//@ endif
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

ShellRoot {
    id: root
    Variants {
        id: bars
        readonly property var chosen: Quickshell.screens.filter(s => Config.c.bar.screens.includes(s.name))
        model: chosen.length ? chosen : Quickshell.screens      // with the chosen one unplugged there must still be a bar
        Bar {}
    }
    Component.onCompleted: { Tools.today; Companion.name; Agents.on }      // counts screen time and remembers the clipboard from the start, and hears the agents
    /// The bar on the screen that is being used.
    function here() {
        const on = Wm.focused?.screens[0]
        return bars.instances.find(b => b.modelData.name === on) ?? bars.instances[0]
    }
    IpcHandler {
        target: "baaaar"
        /// home, quick, launcher, system, weather, claude, session, settings, clipboard, capture, wallpaper; also quick:wifi, home:notes, settings:clock, launcher::
        function toggle(what: string): void {
            const cut = what.indexOf(":"), panel = cut < 0 ? what : what.slice(0, cut), arg = cut < 0 ? "" : what.slice(cut + 1)
            const b = root.here(), from = { home: ["pill", "clock"], quick: ["status", "control", "network"], launcher: ["start"], system: ["cpu", "memory", "temp"], session: ["power", "start"], settings: ["pill"], shelf: ["shelf", "pill"], clipboard: ["clipboard", "pill"], capture: ["capture", "pill"], wallpaper: ["wallpaper", "pill"], module: [arg], app: ["apps"] }[panel] ?? [panel]
            const at = from.map(f => b.isles.find(i => i.name === f && i.shown)).find(i => i)
            b.toggle(panel, at ?? b.isles.find(i => i.name === "pill" && i.shown) ?? b.isles.find(i => i.shown), arg)
        }
        function set(path: string, json: string): void { Config.set(path, JSON.parse(json)) }
        function get(path: string): string { return JSON.stringify(path.split(".").reduce((a, k) => a?.[k], Config.c)) ?? "" }
        /// Any name in core/Acts.qml: night, region, record, pick, dark, awake …
        function act(name: string): void { const b = root.here(); Acts.go(name, b, b.isles.find(i => i.name === name && i.shown) ?? b.isles.find(i => i.name === "pill" && i.shown) ?? b.isles.find(i => i.shown)) }
        /// Puts a file, a link or words on the shelf.
        function shelf(what: string): void { /^(file|https?):\/\//.test(what) ? Shelf.add([what], "") : what[0] === "/" ? Shelf.add([Shelf.url({ path: what })], "") : Shelf.add([], what) }
        /// Asks the companion, and shows the answer.
        function ask(question: string): void { const b = root.here(); b.show("companion", b.isles.find(i => i.name === "companion" && i.shown) ?? b.isles.find(i => i.shown), "ask:" + question) }
        function close(): void { bars.instances.forEach(b => b.close()) }
    }
}
