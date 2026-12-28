pragma Singleton
// The coding agents on this computer: what each is doing, what it asks, and the answer given here. They report through
// agents/emba-hook over Emba's socket; until they are connected, the list of claude-tray says at least who is at work.
import QtQuick
import Quickshell
import Quickshell.Io
import "logic.js" as L

Singleton {
    id: root
    readonly property bool on: Config.c.mod.companion.agents
    readonly property string home: Quickshell.env("HOME")
    readonly property string path: Quickshell.env("EMBA_SOCKET") || (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/emba.sock"

    // ── Who there is ──
    property var map: ({})            // what the hooks said, by session
    property var seen: ({})           // session -> the end that was already looked at
    /// [{ sid, name, agent, state, task, doing, text, since, ts, seen, pid, window }], those that need something first
    readonly property var sessions: {
        if (!on) return []
        const tray = Sys.claude?.sessions ?? [], list = Object.values(map).map(s => Object.assign({ window: tray.find(t => t.session_id === s.sid)?.window ?? "" }, s))
        for (const t of tray) if (!map[t.session_id]) list.push({ sid: t.session_id, agent: "claude", cwd: t.cwd, state: ["waiting", "working", "done"].includes(t.state) ? t.state : "idle", task: "", doing: "", text: "", since: t.ts * 1000, ts: t.ts * 1000, pid: t.pid, window: t.window })
        const rank = s => s.state === "waiting" ? 0 : s.state === "done" && !s.seen ? 1 : s.state === "working" ? 2 : 3
        return list.map(s => Object.assign(s, { name: L.folder(s.cwd, home), seen: seen[s.sid] === s.ts })).sort((a, b) => rank(a) - rank(b) || b.ts - a.ts)
    }
    property var asks: []             // [{ id, sid, name, agent, cwd, tool, full, always, rule, questions, answerable, sock }]
    readonly property var gist: L.gist(sessions, asks)
    readonly property int working: sessions.filter(s => s.state === "working").length
    readonly property var fresh: sessions.filter(s => s.state === "done" && !s.seen)
    signal ended(var session)
    signal asked(var request)

    function look(list) { const n = Object.assign({}, seen); list.forEach(s => n[s.sid] = s.ts); seen = n }
    function show(s) { look([s]); Quickshell.execDetached(["python3", Quickshell.shellPath("agents/window.py"), "show", String(s.pid || 0), s.window || ""]) }

    // ── What they say ──
    function hear(sock, line) {
        let m; try { m = JSON.parse(line) } catch (e) { return }
        if (m.ev === "ipc") { sock.write(JSON.stringify({ reply: m.cmd === "pid" ? "baaaar" : "" }) + "\n"); sock.flush(); return }      // Emba asks before it starts
        const next = L.heard(map, m, Date.now())
        if (next === map) return
        // Anything else from a session means that its terminal went on: what was asked here was answered there.
        if (m.ev !== "PermissionRequest" && m.ev !== "Notification") release(a => a.sid === m.sid)
        map = next
        if (m.ev === "PermissionRequest") {
            if (!/^[A-Za-z0-9_-]{1,128}$/.test(m.id ?? "")) return
            const a = { id: m.id, sid: m.sid, name: L.folder(m.cwd, home), agent: m.agent ?? "claude", cwd: m.cwd ?? "", tool: String(m.tool ?? ""), full: String(m.full || m.target || ""), always: !!m.always, rule: String(m.rule ?? ""),
                questions: Array.isArray(m.questions) ? m.questions.slice(0, 4) : [], answerable: !!m.answerable, sock }
            sock.asks = m.id
            asks = asks.concat(a); asked(a)
        }
        if (m.ev === "Stop") { const s = map[m.sid]; ended(Object.assign({ name: L.folder(s.cwd, home) }, s)); glance.restart() }
    }
    /// The answer the waiting hook hands to its agent. `answers`: { question: chosen words }
    function answer(id, yes, always, answers) {
        const a = asks.find(x => x.id === id)
        if (!a) return
        asks = asks.filter(x => x !== a)
        if (a.sock?.connected) { a.sock.write(JSON.stringify({ behavior: yes ? "allow" : "deny", always: !!always, answers }) + "\n"); a.sock.flush() }
        if (map[a.sid]) map = Object.assign({}, map, { [a.sid]: Object.assign({}, map[a.sid], { state: "working", text: "", ts: Date.now() }) })
    }
    /// Lets go without an answer: the hook then prints nothing and the terminal decides.
    function release(which) {
        const gone = asks.filter(which)
        if (!gone.length) return
        asks = asks.filter(a => !gone.includes(a))
        gone.forEach(a => { if (a.sock?.connected) a.sock.connected = false })
    }
    onOnChanged: if (!on) { release(() => true); map = {} }

    // ── The socket. If Emba itself has it, it stays with Emba. ──
    property bool mine: false
    Socket { id: probe; path: root.path; onConnectedChanged: if (connected) probe.connected = false; onError: if (root.on) root.mine = true }
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: root.on && !root.mine; onTriggered: probe.connected = true }
    SocketServer {
        active: root.on && root.mine
        path: root.path
        handler: Socket {
            id: one
            property string asks: ""
            onConnectedChanged: if (!connected && asks) root.asks = root.asks.filter(a => a.id !== asks)
            parser: SplitParser { onRead: line => root.hear(one, line) }
        }
    }

    // ── A closed terminal says nothing any more, and what is in front of you needs no announcement. ──
    Timer {
        interval: 15000; repeat: true; running: Object.keys(root.map).length > 0
        onTriggered: { reaper.command = ["sh", "-c", 'for p; do [ -d "/proc/$p" ] || echo "$p"; done', "sh"].concat(Object.values(root.map).map(s => String(s.pid)).filter(p => p > 0)); reaper.running = true }
    }
    Process { id: reaper; stdout: StdioCollector { onStreamFinished: {
        const dead = text.split("\n").filter(p => p), n = {}
        if (!dead.length) return
        for (const k in root.map) if (!dead.includes(String(root.map[k].pid))) n[k] = root.map[k]
        root.release(a => !n[a.sid]); root.map = n
    } } }
    Timer { id: glance; interval: 250; onTriggered: if (root.fresh.length && !Wm.kde) { front.command = ["python3", Quickshell.shellPath("agents/window.py"), "seen"].concat(root.fresh.map(s => String(s.pid))); front.running = true } }
    Connections { target: Wm; enabled: root.fresh.length > 0; function onFocusedChanged() { glance.restart() } }
    Process { id: front; stdout: StdioCollector { onStreamFinished: { const pids = text.trim().split(" "), here = root.fresh.filter(s => pids.includes(String(s.pid))); if (here.length) root.look(here) } } }

    // ── Connecting them ──
    property var links: ({})          // agent -> { installed, connected }
    property string trouble: ""
    readonly property var found: Object.keys(links).filter(k => links[k].installed)
    readonly property var apart: found.filter(k => !links[k].connected)
    readonly property var names: ({ claude: "Claude Code", codex: "Codex", gemini: "Gemini", agy: "Antigravity", opencode: "opencode" })
    readonly property var files: ({ claude: "~/.claude/settings.json", codex: "~/.codex/hooks.json", gemini: "~/.gemini/settings.json", agy: "~/.gemini/config/hooks.json", opencode: "~/.config/opencode/plugins/emba.js" })
    function check() { status.running = true }
    function link(yes) { trouble = ""; linker.command = ["python3", Quickshell.shellPath("agents/hooks.py"), yes ? "install" : "uninstall", "--yes"].concat(yes ? apart : found); linker.running = true }
    Process { id: status; command: ["python3", Quickshell.shellPath("agents/hooks.py"), "status"]; stdout: StdioCollector { onStreamFinished: { try { root.links = JSON.parse(text) } catch (e) {} } } }
    Process { id: linker; stderr: StdioCollector { id: moans } onExited: code => { if (code) root.trouble = moans.text.trim().split("\n").pop() || "That did not work"; root.check() } }
    Component.onCompleted: check()
}
