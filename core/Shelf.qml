pragma Singleton
// The shelf: put a file, a picture, a link or words on it, take them off somewhere else.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property var o: Config.c.mod.shelf
    readonly property var items: Config.state.shelf ?? []     // [{ id, name, path | link | text, size, mime, gone }]
    readonly property string dir: (Quickshell.env("BAAAAR_HOME") || (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/baaaar") + "/shelf"
    property var out: []                                      // ids that are being dragged out
    function keep(list) { Config.keep("shelf", list) }
    function id() { return Date.now().toString(36) + Math.random().toString(36).slice(2, 6) }
    function path(url) { try { return decodeURIComponent(url.replace(/^file:\/\/[^/]*/, "")) } catch (e) { return "" } }
    function url(i) { return i.path ? "file://" + i.path.split("/").map(encodeURIComponent).join("/") : i.link ?? "" }
    function name(p) { return p.replace(/\/+$/, "").split("/").pop() }

    /// Takes what a drop brings: files first, then links, then words.
    function take(drop) {
        const u = drop.urls.map(String)
        if (u.length || drop.text.trim()) add(u, drop.text)
        else Sys.say("That could not be read", "Dropping files needs xdg-desktop-portal", "error", 5000)      // Qt gets files through it, and nothing without it
        drop.accept(Qt.CopyAction)
    }
    function add(urls, text) {
        const files = urls.filter(u => u.startsWith("file:")).map(path).filter(p => p), links = urls.filter(u => /^https?:/.test(u))
        if (files.length) o.copy ? run("keep", [dir].concat(files)) : put(files)
        links.forEach(l => /\.(png|jpe?g|webp|gif|svg|avif)([?#]|$)/i.test(l) ? run("fetch", [dir, l]) : lay([{ link: l, name: l.replace(/^https?:\/\/(www\.)?/, "").replace(/\/$/, "") }]))
        if (!urls.length && text.trim()) lay([{ text, name: text.trim().split("\n")[0].slice(0, 60) }])
    }
    /// The newest is first, and nothing is there twice.
    function lay(list) {
        const now = list.map(i => Object.assign({ id: id() }, i)), same = (a, b) => a.path === b.path && a.link === b.link && a.text === b.text
        keep(now.concat(items.filter(i => !now.some(n => same(n, i)))))
        Sys.say(list.length > 1 ? list.length + " things on the shelf" : "On the shelf", list.length > 1 ? "" : list[0].name, "inventory_2", 2600)
    }
    function put(files) { lay(files.map(p => ({ path: p, name: name(p) }))); look() }
    /// What was made here goes to the trash with it, files elsewhere are never touched.
    function drop(ids) {
        const mine = items.filter(i => ids.includes(i.id) && i.path?.startsWith(dir + "/") && !i.gone).map(i => i.path)
        if (mine.length) Quickshell.execDetached(["gio", "trash", "--"].concat(mine))
        keep(items.filter(i => !ids.includes(i.id)))
    }
    function copy(list) {
        const files = list.filter(i => i.path || i.link)
        if (files.length) Quickshell.execDetached([script, "copy"].concat(files.map(url)))
        else Quickshell.clipboardText = list.map(i => i.text).join("\n")
        Sys.say("Copied", list.length > 1 ? list.length + " things, ready to paste" : list[0].name, "content_copy", 2200)
    }
    function open(i) { if (i.text) Quickshell.clipboardText = i.text; else Qt.openUrlExternally(url(i)) }
    function show(i) { Quickshell.execDetached(["sh", "-c", 'busctl --user call org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1 ShowItems ass 1 "$1" "" >/dev/null 2>&1 || xdg-open "$2"', "sh", url(i), url({ path: i.path.slice(0, i.path.lastIndexOf("/")) || "/" })]) }
    /// Text to drag along with `list`, for programs that do not take files.
    function mime(list) {
        const urls = list.map(url).filter(u => u), words = list.map(i => i.text ?? i.path ?? i.link).join("\n")
        return urls.length ? { "text/uri-list": urls.join("\r\n") + "\r\n", "text/plain": words } : { "text/plain": words, "text/plain;charset=utf-8": words }
    }
    /// After something was dragged out: what was moved away, or should not stay, leaves the shelf.
    function taken(ids, landed) { out = []; if (landed && !o.stay) keep(items.filter(i => !ids.includes(i.id))); moved = ids; look() }
    property var moved: []

    readonly property string script: Quickshell.shellPath("core/shelf.sh")
    property var jobs: []
    function run(what, args) { jobs = jobs.concat([[script, what].concat(args)]); next() }
    function next() { if (worker.running || !jobs.length) return; worker.command = jobs[0]; jobs = jobs.slice(1); worker.running = true }
    Process {
        id: worker
        stdout: StdioCollector { id: said }
        onExited: code => {
            const lines = said.text.split("\n").filter(l => l), what = command[1]
            if (what === "paste") { const f = lines.filter(l => l.startsWith("file ")).map(l => l.slice(5)); if (f.length) root.add(f.map(p => p.startsWith("file:") ? p : root.url({ path: p })), ""); else if (lines[0] === "words") root.add([], Quickshell.clipboardText); else Sys.say("Nothing to paste", "The clipboard is empty", "content_paste", 2600) }
            else if (lines.length) root.put(lines)
            else if (what === "fetch") root.lay([{ link: command[3], name: command[3] }])      // then at least the link
            else Sys.say("Could not keep that", "", "error", 3000)
            Qt.callLater(root.next)
        }
    }
    function paste() { run("paste", [dir]) }
    function look() { const files = items.filter(i => i.path); if (!files.length || eye.running) return; eye.ids = files.map(i => i.id); eye.command = [script, "look"].concat(files.map(i => i.path)); eye.running = true }
    Process {
        id: eye
        property var ids: []
        stdout: StdioCollector { onStreamFinished: {
            const found = {}; text.split("\n").forEach((l, n) => { const [size, is, mime] = l.split("\t"); if (is) found[eye.ids[n]] = { size: +size, mime, gone: is === "gone" } })
            const next = root.items.filter(i => !(found[i.id]?.gone && root.moved.includes(i.id))).map(i => found[i.id] ? Object.assign({}, i, found[i.id]) : i)
            root.moved = []
            if (JSON.stringify(next) !== JSON.stringify(root.items)) root.keep(next)
        } }
    }
}
