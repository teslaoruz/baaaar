pragma Singleton
// What the computer is doing. The interface only reads from here, so another system needs another Sys and Wm, not another bar.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "logic.js" as L

Singleton {
    id: root
    readonly property var mod: Config.c.mod
    readonly property var placed: [].concat(Config.c.bar.left, Config.c.bar.center, Config.c.bar.right)
    property int watchers: 0          // open panels and unfolded bars that show the load
    readonly property bool seen: ["cpu", "memory", "net", "network", "gpu", "temp"].some(m => placed.includes(m) && !(placed.includes("more") && Config.c.bar.tucked.includes(m)))
    property bool home: false         // the home panel is open
    readonly property string user: Quickshell.env("USER") ?? ""
    property string fullName: ""
    readonly property string name: mod.pill.name || fullName.split(" ")[0] || user

    // ── Time ──
    SystemClock { id: clock; precision: root.counting || /s/.test(root.mod.clock.time) ? SystemClock.Seconds : SystemClock.Minutes }   // every tick wakes all that shows the time
    property bool counting: false     // set a moment later, because the clock itself ends a timer
    readonly property bool counts: Tools.recording || !!timer
    onCountsChanged: Qt.callLater(() => { root.counting = root.counts })
    readonly property date now: clock.date
    readonly property date minute: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate(), clock.hours, clock.minutes)

    // ── Load ──
    property real cpu: 0
    property real memUsed: 0
    property real memTotal: 1
    property real down: 0
    property real up: 0
    property var cores: []            // 0..1 for each
    property var coresWas: []
    property real gpu: 0
    property real temp: 0             // of the processor, in °C
    property var gpuPast: []
    property var tempPast: []
    property var downPast: []
    property var upPast: []
    property string gpuFile: ""
    property string tempFile: ""
    property real uptime: 0
    property var disks: []            // [{ at, size, free }]
    property var cpuPast: []
    property var memPast: []
    property var netPast: []
    property real diskFree: 0
    property real diskTotal: 1
    onWatchersChanged: if (watchers) Qt.callLater(() => { up_.reload(); root.uptime = parseFloat(up_.text()); root.threads() })
    function threads() {
        const now = stat.text().split("\n").filter(l => /^cpu\d/.test(l)).map(l => { const n = l.split(/\s+/).slice(1).map(Number); return [n.slice(0, 8).reduce((a, b) => a + b, 0), n[3] + n[4]] })
        cores = now.map((c, i) => { const was = coresWas[i] ?? [0, 0], all = c[0] - was[0]; return all > 0 ? 1 - (c[1] - was[1]) / all : cores[i] ?? 0 })
        coresWas = now
    }
    property var last: ({ busy: 0, all: 0, rx: 0, tx: 0, at: 0 })

    Process {
        running: true
        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && echo \"g $f\" && break; done; for w in k10temp coretemp cpu_thermal zenpower acpitz; do for n in /sys/class/hwmon/hwmon*/name; do [ \"$(cat $n)\" = $w ] && [ -r \"${n%name}temp1_input\" ] && echo \"t ${n%name}temp1_input\" && exit; done; done"]
        stdout: SplitParser { onRead: l => { if (l[0] === "g") root.gpuFile = l.slice(2); else root.tempFile = l.slice(2) } }
    }
    FileView { id: gpuNow; path: root.gpuFile; blockAllReads: true; printErrors: false }
    FileView { id: tempNow; path: root.tempFile; blockAllReads: true; printErrors: false }
    FileView { id: up_; path: "/proc/uptime"; blockAllReads: true }
    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: mem; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: dev; path: "/proc/net/dev"; blockAllReads: true }
    Timer {
        interval: root.watchers > 0 || root.seen ? 2000 : 15000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0 || ["cpu", "memory", "net", "network", "gpu", "temp"].some(m => root.placed.includes(m))
        onTriggered: {
            stat.reload(); mem.reload(); dev.reload()
            const t = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number), all = t.reduce((a, b) => a + b, 0), busy = all - t[3] - t[4]
            const kb = k => +(new RegExp("^" + k + ":\\s+(\\d+)", "m").exec(mem.text())?.[1] ?? 0) * 1024
            let rx = 0, tx = 0
            for (const l of dev.text().split("\n")) {
                const m = /^\s*(\S+):\s*(.*)/.exec(l)
                if (!m || /^(lo|docker|br-|veth|virbr|tun|tap|wg)/.test(m[1])) continue
                const n = m[2].split(/\s+/).map(Number)
                rx += n[0]; tx += n[8]
            }
            const at = Date.now(), was = root.last, s = (at - was.at) / 1000
            root.memTotal = kb("MemTotal"); root.memUsed = root.memTotal - kb("MemAvailable")
            if (was.at) {
                root.cpu = all > was.all ? (busy - was.busy) / (all - was.all) : 0
                root.down = Math.max(0, rx - was.rx) / s; root.up = Math.max(0, tx - was.tx) / s
                const push = (a, v) => a.concat(v).slice(-40)
                root.cpuPast = push(root.cpuPast, root.cpu)
                root.memPast = push(root.memPast, root.memUsed / root.memTotal)
                root.netPast = push(root.netPast, root.down + root.up)
                root.downPast = push(root.downPast, root.down); root.upPast = push(root.upPast, root.up)
                if (root.gpuFile) { gpuNow.reload(); root.gpu = (+gpuNow.text() || 0) / 100; root.gpuPast = push(root.gpuPast, root.gpu) }
                if (root.tempFile) { tempNow.reload(); root.temp = (+tempNow.text() || 0) / 1000; root.tempPast = push(root.tempPast, root.temp / 100) }
                if (root.watchers) { up_.reload(); root.uptime = parseFloat(up_.text()); root.threads() }
            }
            root.last = { busy, all, rx, tx, at }
        }
    }
    Process {
        id: df
        command: ["df", "-B1", "--output=size,avail", root.mod.disk.path || "/"]
        stdout: StdioCollector { onStreamFinished: { const n = text.trim().split("\n").pop().trim().split(/\s+/).map(Number); if (n[0] > 0) { root.diskTotal = n[0]; root.diskFree = n[1] } } }
    }
    Process {
        id: mounts
        command: ["df", "-B1", "-l", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "--output=source,size,avail,target"]
        stdout: StdioCollector { onStreamFinished: {
            const seen = {}
            root.disks = text.trim().split("\n").slice(1).map(l => l.trim().split(/\s+/)).filter(p => +p[1] > 2e9 && !seen[p[0]] && (seen[p[0]] = true)).map(p => ({ at: p.slice(3).join(" "), size: +p[1], free: +p[2] })).slice(0, 4)
        } }
    }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: root.watchers > 0 || root.placed.includes("disk"); onTriggered: { df.running = true; if (root.watchers) mounts.running = true } }

    // ── Sound ──
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isSink && n.isStream)
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string volumeIcon: muted || !volume ? "volume_off" : volume < 0.34 ? "volume_down" : "volume_up"
    PwObjectTracker { objects: [root.sink, root.source].concat(root.sinks, root.streams, root.sources).filter(n => n) }
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    /// Programs that listen; the sound wave listens too, but only to what is played.
    readonly property var listening: Pipewire.nodes.values.filter(n => n.audio && n.isStream && !n.isSink && !/cava|quickshell|noctalia/i.test(n.name + (n.properties?.["application.name"] ?? "")))
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false
    function setMic(v) { if (source?.audio) { source.audio.muted = false; source.audio.volume = Math.min(1, Math.max(0, v)) } }
    function mute() { if (sink?.audio) sink.audio.muted = !muted }
    function muteMic() { if (source?.audio) source.audio.muted = !micMuted }
    function setVolume(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = Math.min(1, Math.max(0, v)) } }

    // ── Brightness: the first panel that is not a leftover of a second graphics card ──
    property string light: ""
    property real lightMax: 1
    property real brightness: 0
    Process {
        running: true
        command: ["sh", "-c", "cd /sys/class/backlight 2>/dev/null && for d in amdgpu* intel* acpi* *; do [ -r \"$d/brightness\" ] && echo \"$d $(cat $d/max_brightness)\" && break; done"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(" "); if (p.length === 2) { root.lightMax = +p[1]; root.light = p[0] } } }
    }
    FileView {
        path: root.light ? "/sys/class/backlight/" + root.light + "/brightness" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.brightness = +text() / root.lightMax
    }
    function setBrightness(v) {
        brightness = Math.min(1, Math.max(0.01, v))
        Quickshell.execDetached(["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", light, String(Math.round(brightness * lightMax))])
    }

    property bool awake: false        // the screen stays on

    // ── Battery, network, Bluetooth ──
    readonly property var battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice : null
    readonly property bool plugged: !UPower.onBattery
    readonly property string batteryIcon: {
        const p = battery?.percentage ?? 0
        if (plugged) return p > 0.95 ? "battery_charging_full" : "battery_charging_" + [20, 30, 50, 60, 80, 90].reduce((a, b) => Math.abs(b - p * 100) < Math.abs(a - p * 100) ? b : a)
        return p > 0.95 ? "battery_full" : "battery_" + Math.min(6, Math.floor(p * 7)) + "_bar"
    }
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property string netName: wired ? "Ethernet" : network?.name ?? ""
    readonly property string netIcon: wired ? "lan" : network ? bars(network.signalStrength) : Networking.wifiEnabled ? "signal_wifi_0_bar" : "wifi_off"
    function bars(s) { return s > 0.62 ? "wifi" : s > 0.3 ? "wifi_2_bar" : "wifi_1_bar" }
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var headset: Bluetooth.devices.values.find(d => d.connected) ?? null

    // ── Music ──
    readonly property var ignored: Config.c.services.ignore.toLowerCase().split(",").map(t => t.trim()).filter(t => t)
    // Some browsers announce the same music twice; of equals, the one that has a cover knows more.
    readonly property var player: Mpris.players.values.filter(p => !/playerctld/.test(p.dbusName) && p.trackTitle && !root.ignored.some(i => (p.dbusName + " " + p.identity).toLowerCase().includes(i)))
        .sort((a, b) => (b.isPlaying - a.isPlaying) || (!!b.trackArtUrl - !!a.trackArtUrl) || (!!b.trackArtist - !!a.trackArtist))[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player ? L.song(player.trackTitle) : ""
    readonly property string artist: player?.trackArtist ?? ""
    Timer { interval: 250; repeat: true; running: root.playing && (root.home || root.lines.length > 0); onTriggered: root.player.positionChanged() }

    // The colour of the cover.
    readonly property color tint: cover.colour ?? Theme.accent
    ColorQuantizer {
        id: cover
        readonly property var pick: L.accent(colors.map(c => ({ h: Math.max(0, c.hslHue), s: c.hslSaturation, l: c.hslLightness })))
        readonly property var colour: source != "" && pick ? Qt.hsla(pick.h, pick.s, Theme.dark ? pick.l : 0.42, 1) : null
        source: root.player?.trackArtUrl ?? ""
        depth: 3; rescaleSize: 48
    }

    property var wave: []             // 0..1 for each bar; empty without cava
    Process {
        running: root.playing && ((root.mod.pill.wave && root.placed.includes("pill")) || root.placed.includes("wave") || root.home)
        command: ["setpriv", "--pdeathsig", "TERM", "cava", "-p", Quickshell.shellPath("core/cava.ini")]
        stdout: SplitParser { onRead: line => root.wave = line.split(";").slice(0, 12).map(v => v / 100) }
        onRunningChanged: if (!running) root.wave = []
    }

    // ── Lyrics ──
    property var lines: []
    readonly property var sung: lines.length ? L.sing(lines, (player?.position ?? 0) + 0.25, mod.lyrics.chunk) : ({ s: "", sung: 0 })
    readonly property string line: sung.s
    readonly property string wanted: (mod.pill.lyrics || placed.includes("lyrics")) && playing && title && artist ? title + "\n" + artist : ""
    onWantedChanged: { lines = []; if (wanted) ask.restart() }
    Timer {
        id: ask
        interval: 700                 // players announce the title a moment before the artist
        onTriggered: {
            const song = root.wanted, [t, a] = song.split("\n")
            root.fetch("https://lrclib.net/api/search?track_name=" + encodeURIComponent(t) + "&artist_name=" + encodeURIComponent(a), found => {
                if (song === root.wanted) root.lines = L.lrc(found.find(f => f.syncedLyrics)?.syncedLyrics)
            })
        }
    }
    function fetch(url, done, failed) {
        const r = new XMLHttpRequest()
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE) return
            let v
            try { v = JSON.parse(r.responseText) } catch (e) {}
            r.status === 200 && v ? done(v) : failed?.(r.status === 429 ? "The forecast is busy, trying again" : "No connection")
        }
        r.open("GET", url)
        r.send()
    }

    // ── Weather: silent until a town is set ──
    property var weather: null        // open-meteo's answer
    property string weatherNote: ""
    readonly property string town: mod.weather.place
    onTownChanged: townTyped.restart()
    Timer {
        id: townTyped
        interval: 900
        onTriggered: {
            root.weather = null; root.weatherNote = ""; interval = 900
            const kept = Config.state.town
            if (!root.town || kept?.asked === root.town) return forecast.restart()
            root.fetch("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(root.town), r => {
                const p = r.results?.[0]
                if (!p) return root.weatherNote = "No such town"
                Config.keep("town", { asked: root.town, name: p.name, lat: p.latitude, lon: p.longitude })
                forecast.restart()
            }, why => { root.weatherNote = why; townTyped.interval = 300000; townTyped.restart() })
        }
    }
    Timer {
        id: forecast
        interval: 1200000; repeat: true; triggeredOnStart: true
        running: !!root.town
        onTriggered: {
            const p = Config.state.town
            if (!root.town || p?.asked !== root.town) return
            // The last answer is good for a while: the service counts requests for each address, and a phone's is shared.
            const kept = Config.state.forecast, key = [p.lat, p.lon, root.mod.weather.units].join(), age = kept?.key === key ? Date.now() - kept.at : Infinity
            if (age < 21600000 && kept.data) root.weather = kept.data
            interval = 1200000
            if (age < 1140000) return
            root.fetch("https://api.open-meteo.com/v1/forecast?timezone=auto&forecast_days=6&latitude=" + p.lat + "&longitude=" + p.lon + "&temperature_unit=" + root.mod.weather.units
                + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max",
                r => { root.weather = r; root.weatherNote = ""; Config.keep("forecast", { key, at: Date.now(), data: r }) }, why => { root.weatherNote = why; forecast.interval = 300000 })
        }
    }
    /// The sky for the shader: from the forecast, or a fair day from six to six.
    readonly property var heaven: {
        const d = weather?.daily, t = minute.getTime() / 60000
        const local = iso => { const [, h, m] = /T(\d+):(\d+)/.exec(iso); return +h * 60 + +m }
        const n = weather ? (Date.now() / 60000 + weather.utc_offset_seconds / 60) % 1440 : minute.getHours() * 60 + minute.getMinutes()
        const rise = d ? local(d.sunrise[0]) : 390, set = d ? local(d.sunset[0]) : 1110
        const step = v => { const x = Math.min(1, Math.max(0, v)); return x * x * (3 - 2 * x) }
        return Object.assign(L.heaven(weather?.current.weather_code ?? 1), { rise, set, now: n, day: step((n - rise + 25) / 60) * step((set + 25 - n) / 60), dusk: Math.max(1 - Math.abs(n - rise) / 55, 1 - Math.abs(n - set) / 55, 0), up: n > rise && n < set })
    }
    readonly property string units: mod.weather.units
    onUnitsChanged: if (town) forecast.restart()

    // ── Claude Code: written by bloom-bar's background service, if that is installed ──
    property var claude: null
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/claude-tray/status.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.claude = JSON.parse(text()) } catch (e) {} }   // caught while being written; the next change brings it
    }

    // ── Timer ──
    property var timer: null          // { total, end, left (while paused), focus }
    readonly property real left: !timer ? 0 : timer.left ?? Math.max(0, (timer.end - now.getTime()) / 1000)
    function startTimer(seconds, focus) { timer = { total: seconds, end: Date.now() + seconds * 1000, focus: !!focus } }
    function pauseTimer() {
        timer = timer.left === undefined ? Object.assign({}, timer, { left: left }) : { total: timer.total, end: Date.now() + timer.left * 1000, focus: timer.focus, rest: timer.rest }
    }
    readonly property int focused: Config.state.focus?.day === Qt.formatDate(minute, "yyyy-MM-dd") ? Config.state.focus.n : 0
    onLeftChanged: if (timer && left <= 0) {
        const was = timer
        timer = null
        Quickshell.execDetached(["canberra-gtk-play", "-i", "complete"])
        if (!was.focus) return say(was.rest ? "Back to it" : "Time is up", (was.total < 60 ? was.total + " s" : L.span(was.total)) + " have passed", "alarm", 12000)
        const n = focused + 1, rest = n % 4 ? 300 : 900
        Config.keep("focus", { day: Qt.formatDate(minute, "yyyy-MM-dd"), n: n })
        say("Well done, that was number " + n + " today", "Take " + L.span(rest), "local_cafe", 9000)
        startTimer(rest); timer = Object.assign({}, timer, { rest: true })
    }

    // ── Messages over the bar ──
    property var toast: null          // { title, body, icon, image, note }
    function say(title, body, icon, ms, more) { toast = Object.assign({ title, body, icon }, more); toastEnd.interval = ms || 5000; toastEnd.restart() }
    Timer { id: toastEnd; interval: 5000; onTriggered: root.toast = null }
    function dismissToast() { toast?.note?.dismiss(); toast = null }

    // ── Notifications: only if nobody else shows them, or if told to ──
    readonly property string notify: Config.c.services.notifications
    property bool nobody: false
    property bool quiet: false
    readonly property var notes: server.item?.trackedNotifications.values ?? []
    readonly property bool serving: notify === "on" || (notify === "auto" && nobody)
    Timer { interval: 8000; running: root.notify === "auto"; onTriggered: owner.running = true }   // others may start after us
    Process {
        id: owner
        command: ["busctl", "--user", "--acquired", "--no-legend", "list"]
        stdout: StdioCollector { onStreamFinished: root.nobody = !/^org\.freedesktop\.Notifications\s/m.test(text) }
    }
    Loader {
        id: server
        active: root.serving
        sourceComponent: NotificationServer {
            actionsSupported: true; imageSupported: true; bodySupported: true; keepOnReload: true
            onNotification: n => {
                n.tracked = true
                if (root.quiet && n.urgency !== NotificationUrgency.Critical) return
                root.toast = { title: n.summary || n.appName, body: n.body.replace(/<[^>]*>/g, "").replace(/\s+/g, " "), icon: "notifications", image: n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : ""), note: n }
                toastEnd.interval = n.expireTimeout > 0 ? Math.min(15000, n.expireTimeout) : 6000
                toastEnd.restart()
            }
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: root.fullName = text.trim() }
    }
    Connections { target: Config; function onProblemChanged() { if (Config.problem) root.say("config.json has a mistake", Config.problem, "error", 10000) } }
}
