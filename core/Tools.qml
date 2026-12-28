pragma Singleton
// Things the bar can do with other programs: clipboard, screenshots, recording, night light, wallpapers.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "logic.js" as L

Singleton {
    id: root
    readonly property var s: Config.c.services
    property var has: ({})            // program -> true
    property string screen: ""        // the one the bar was last used on
    Process {
        running: true
        command: ["sh", "-c", "for t in cava wl-paste grim slurp spectacle swappy satty tesseract hyprpicker wlsunset hyprsunset gammastep gpu-screen-recorder wf-recorder nmcli noctalia; do command -v $t >/dev/null && echo $t; done; rm -rf \"$XDG_RUNTIME_DIR/baaaar-clips\""]
        stdout: StdioCollector { onStreamFinished: { const h = {}; text.trim().split("\n").forEach(t => h[t] = true); root.has = h } }
    }
    readonly property bool shoots: !!(has.grim && has.slurp) || !!has.spectacle
    /// A command that gets `signal` when the bar is gone, however it went. Without this the helpers would outlive it.
    function bound(signal, ...line) { return ["setpriv", "--pdeathsig", signal].concat(line) }
    function run(...line) { Quickshell.execDetached(line) }

    // ── Clipboard: kept in memory only ──
    property var clips: []            // [{ text } or { image }], newest first
    component Watch: Process {
        property string kind
        running: root.s.clipboard && !!root.has["wl-paste"]
        command: root.bound("TERM", "wl-paste", "--type", kind, "--watch", Quickshell.shellPath("core/clip.sh"), kind)
        stdout: SplitParser { onRead: line => root.took(line) }
    }
    Watch { kind: "text" }
    Watch { kind: "image/png" }
    function took(line) {
        const kind = line.slice(0, line.indexOf(" ")), rest = line.slice(kind.length + 1)
        let clip = { image: rest }
        if (kind === "text") {
            let t = null
            for (let i = 0; i < 4 && t === null; i++) try { t = decodeURIComponent(rest.slice(0, rest.length - i * 3)) } catch (e) {}   // the cut may be inside a letter
            if (!t || !t.trim()) return
            clip = { text: t }
        }
        const list = [clip].concat(clips.filter(c => c.pin || clip.image || c.text !== clip.text)), images = list.filter(c => c.image && !c.pin), keep = list.filter((c, i) => c.pin || (i < 60 && images.indexOf(c) < 8))
        list.filter(c => c.image && !keep.includes(c)).forEach(c => run("rm", "-f", c.image))
        clips = keep
    }
    function copy(c) { c.image ? run("sh", "-c", 'wl-copy -t image/png < "$1"', "sh", c.image) : Quickshell.clipboardText = c.text }
    function drop(c) { clips = clips.filter(x => x !== c); if (c.image) run("rm", "-f", c.image) }
    function pin(c) { clips = clips.map(x => x === c ? Object.assign({}, x, { pin: !x.pin }) : x) }
    function forget() { clips.filter(c => c.image && !c.pin).forEach(c => run("rm", "-f", c.image)); clips = clips.filter(c => c.pin) }

    // ── Screenshots ──
    function shoot(kind) { shot.kind = kind; wait.restart() }
    Timer { id: wait; interval: 420; onTriggered: shot.running = true }   // until the panel is gone from the picture
    Process {
        id: shot
        property string kind: "region"
        command: [Quickshell.shellPath("core/shot.sh"), kind, root.s.shots, root.screen]
        stdout: StdioCollector { onStreamFinished: {
            const t = text.trim()
            if (t.startsWith("words")) Sys.say(t.length > 6 ? "Copied the words" : "No words found there", t.slice(6), "text_fields", 6000)
            else if (t.startsWith("file ")) Sys.say("Saved and copied", t.slice(5).split("/").pop(), "image", 6000, { image: "file://" + t.slice(5), open: t.slice(5) })
        } }
    }

    // ── Recording ──
    readonly property bool recording: rec.running
    property real since: 0
    property string film: ""
    function record() {
        if (recording) return rec.signal(2)
        const dir = "${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"
        rec.command = root.bound("INT", "sh", "-c", `d="${dir}"; mkdir -p "$d"; f="$d/$(date +'Recording %Y-%m-%d %H-%M-%S').mp4"; echo "$f"; ` + (has["gpu-screen-recorder"] ? 'exec gpu-screen-recorder -w "$1" -f 60 -a default_output -o "$f"' : 'exec wf-recorder -a -o "$1" -f "$f"'), "sh", screen || "screen")
        film = ""; since = Date.now(); rec.running = true
    }
    Process {
        id: rec
        stdout: SplitParser { onRead: l => { if (!root.film) root.film = l } }
        onExited: code => Date.now() - root.since > 1500 ? Sys.say("Recording saved", root.film.split("/").pop(), "movie", 7000, { open: root.film }) : Sys.say("Could not record", "The recorder stopped by itself", "error")
    }

    // ── Colours from the screen ──
    readonly property var picked: Config.state.picked ?? []
    function pick() { pickWait.restart() }
    Timer { id: pickWait; interval: 420; onTriggered: picker.running = true }
    Process {
        id: picker
        command: ["sh", "-c", "case $XDG_CURRENT_DESKTOP in *niri*) niri msg pick-color ;; *KDE*) printf '#%06x\\n' $(( $(busctl --user call org.kde.KWin /ColorPicker org.kde.kwin.ColorPicker pick | cut -d' ' -f2) & 0xffffff )) ;; *) hyprpicker -f hex ;; esac | grep -oiE '#[0-9a-f]{6}'"]
        stdout: StdioCollector { onStreamFinished: {
            const c = text.trim().toLowerCase()
            if (!c) return
            Quickshell.clipboardText = c
            Config.keep("picked", [c].concat(root.picked.filter(p => p !== c)).slice(0, 14))
            Sys.say(c, "Copied", "palette", 5000, { colour: c })
        } }
    }

    // ── Night light ──
    property bool night: false
    readonly property string warm: Wm.hypr && has.hyprsunset ? "hyprsunset" : has.wlsunset ? "wlsunset" : has.gammastep ? "gammastep" : ""
    readonly property bool dark: s.night === "sun" && !Sys.heaven.up
    onDarkChanged: night = dark
    property int warmth: s.warmth
    onWarmthChanged: if (night) { night = false; again.restart() }
    Timer { id: again; interval: 500; onTriggered: root.night = true }
    Process {
        running: root.night && !!root.warm
        command: root.warm === "hyprsunset" ? root.bound("TERM", "hyprsunset", "-t", String(root.warmth)) : root.warm === "gammastep" ? root.bound("TERM", "gammastep", "-P", "-O", String(root.warmth))
            : root.bound("TERM", "wlsunset", "-S", "06:00", "-s", "18:00", "-t", String(root.warmth), "-T", String(root.warmth + 1))   // both ends the same: always on
    }

    // ── Wallpapers ──
    property var walls: []
    readonly property string wallDir: (s.wallpapers || "~/Pictures/Wallpapers").replace(/^~/, Quickshell.env("HOME"))
    function findWalls() { walls = []; finder.running = true }
    Process {
        id: finder
        command: ["find", "-L", root.wallDir, "-maxdepth", "4", "-type", "f", "-size", "+20k", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector { onStreamFinished: { root.walls = text.trim().split("\n").filter(f => f).sort(); if (root.dice) { root.dice = false; root.shuffle() } } }
    }
    property bool dice: false
    function wall(file) { run(Quickshell.shellPath("core/wallpaper.sh"), "set", file); Theme.look() }
    function shuffle() { if (walls.length) wall(walls[Math.floor(Math.random() * walls.length)]); else if (!dice) { dice = true; findWalls() } }

    // ── Updates ──
    property var updates: []
    Process { id: updater; command: [Quickshell.shellPath("core/updates.sh")]; stdout: StdioCollector { onStreamFinished: root.updates = text.trim().split("\n").filter(l => l) } }
    Timer { interval: Config.c.mod.updates.hours * 3600000; repeat: true; triggeredOnStart: true; running: Sys.placed.includes("updates"); onTriggered: updater.running = true }

    // ── Private networks ──
    property var vpns: []             // [{ name, id, on }]
    function findVpns() { if (has.nmcli) vpn.running = true }
    function flipVpn(v) { run("nmcli", "connection", v.on ? "down" : "up", "uuid", v.id); vpnAgain.restart() }
    Timer { id: vpnAgain; interval: 2500; onTriggered: root.findVpns() }
    Process {
        id: vpn
        command: ["nmcli", "-t", "-f", "UUID,TYPE,ACTIVE,NAME", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: root.vpns = text.trim().split("\n").map(l => l.split(":")).filter(p => p[1] === "vpn" || p[1] === "wireguard").map(p => ({ id: p[0], on: p[2] === "yes", name: p.slice(3).join(":") })) }
    }

    // ── Screen time: which app was in front, for the last week ──
    property var times: Config.state.times ?? ({})      // day -> app -> seconds
    readonly property string today: Qt.formatDate(Sys.minute, "yyyy-MM-dd")
    IdleMonitor { id: idle; timeout: 120; respectInhibitors: false; enabled: root.s.time }
    Timer {
        property int n: 0
        interval: 15000; repeat: true; running: root.s.time && !idle.isIdle
        onTriggered: {
            const a = Wm.focused?.app
            if (!a) return
            const all = Object.assign({}, root.times), day = Object.assign({}, all[root.today])
            day[a] = (day[a] ?? 0) + 15; all[root.today] = day
            Object.keys(all).sort().slice(0, -7).forEach(d => delete all[d])
            root.times = all
            if (++n % 8 === 0) Config.keep("times", all)
        }
    }
}
