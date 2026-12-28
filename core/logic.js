.pragma library
// Everything that can be decided without a screen. Tested by test.mjs.

// ── Defaults: every option there is. The user's file only holds what they changed. ──
var DEFAULTS = {
    bar: {
        edge: "bottom", align: "centred", join: "islands", capsules: false, ends: 0,
        left: ["start", "workspaces", "apps"], center: ["pill"], right: ["cpu", "memory", "claude", "shelf", "tray", "keyboard", "more", "notifications", "status", "clock", "companion"],
        tucked: ["cpu", "memory", "claude", "shelf", "tray", "keyboard"],      // behind the arrow until it is pressed or they have something to say
        height: 40, gap: 8, part: 8, margin: 8, padding: 12, scale: 1, hide: "never", screens: []
    },
    look: {
        theme: "auto", palette: "baaaar", accent: "#8b7cff", background: "#14131a", text: "#f6f6f8", wallpaper: "", black: false,
        colour: "duo", badge: "none", hero: "plain", sheen: 0.5, grain: 0, icons: "rounded", filled: true, stroke: 450,
        fill: "glass", opacity: 0.72, blur: true, radius: 13, panelRadius: 16, border: 1, shadow: 0.4, font: "", weight: 500, appIcons: ""
    },
    motion: { on: true, speed: 1.15, bounce: 0, magnify: 0, unfold: false },
    colors: {},   // module name -> its own colour
    on: {},       // module name -> { left, middle, right, up, down }: a command, or "panel:<name>", or "do:<action>"
    power: { items: ["lock", "sleep", "hibernate", "logout", "restart", "off"] },
    quick: { tiles: ["dark", "awake", "night", "quiet", "focus", "look", "region", "pick", "wallpaper"] },
    mod: {
        start: { icon: "" },      // "" is four squares
        workspaces: { style: "numbers", empty: true },
        apps: { pinned: [], size: 28, plate: true, mark: "dash", here: false },
        pill: { idle: "none", name: "", volume: true, wave: false, lyrics: false, width: 200 },
        media: { title: false, width: 180, hide: true },
        lyrics: { width: 240, chunk: 32, karaoke: true, hide: false },
        wave: { bars: 12, width: 70, idle: false },
        cpu: { graph: "none", text: true }, memory: { graph: "none", text: true, amount: false },
        gpu: { graph: "none", text: true }, temp: { graph: "none", text: true }, disk: { graph: "none", text: true, path: "/" },
        net: { graph: "none", text: true },
        status: { percent: true },
        network: { name: true, width: 130 }, bluetooth: { name: false }, volume: { percent: true }, mic: { percent: false },
        brightness: { percent: true }, battery: { look: "shape", percent: true, low: 20 },
        clock: { time: "HH:mm", date: "ddd d", roll: true },
        weather: { place: "", lat: 0, lon: 0, units: "celsius", words: false },
        claude: { graph: "icon", text: true, count: "used" },
        title: { width: 260 },
        keyboard: { labels: "", flag: false }, notifications: { hide: true }, locks: { always: false }, updates: { hours: 3, hide: true },
        shelf: { count: true, hide: false, copy: false, stay: true },
        companion: { name: "Baa", mark: "sheep", words: false, talk: true, agents: true, limits: 80,
            brain: "claude", model: "claude-opus-5-6", effort: "low", web: true, knows: true, does: true, about: "", url: "http://127.0.0.1:8080", start: "" },
        tray: { plain: true }, more: {}, power: {}, privacy: {}, todo: {}, spacer: { width: 16 }, spacer2: { width: 16 }, divider: {}, divider2: {}
    },
    custom: {},   // name -> { icon, text, exec, every, click }
    services: {
        notifications: "auto", weekStart: 1, lock: "loginctl lock-session", search: "https://duckduckgo.com/?q=", ignore: "",
        clipboard: true, wallpapers: "", shots: "", warmth: 4000, night: "off", time: true
    }
}

var MODULES = {
    start: "Start button", workspaces: "Workspaces", apps: "Apps", pill: "Pill", media: "Music", lyrics: "Lyrics", wave: "Sound wave",
    cpu: "Processor", memory: "Memory", gpu: "Graphics", temp: "Temperature", disk: "Disk", net: "Network speed",
    status: "Status", network: "Network", bluetooth: "Bluetooth", volume: "Volume", mic: "Microphone", brightness: "Brightness", battery: "Battery",
    clock: "Clock", weather: "Weather", claude: "Claude limits", title: "Window title", tray: "Tray", keyboard: "Keyboard layout",
    notifications: "Notifications", todo: "To do", shelf: "Shelf", companion: "Companion", locks: "Caps and Num Lock", privacy: "Microphone in use", updates: "Updates",
    control: "Quick settings", clipboard: "Clipboard", capture: "Capture", wallpaper: "Wallpaper", emoji: "Emoji", pick: "Colour picker", record: "Record screen",
    dark: "Dark or light", night: "Night light", awake: "Stay awake", quiet: "Quiet", focus: "Focus timer", profile: "Power profile", settings: "Settings", power: "Power",
    lock: "Lock", sleep: "Sleep", logout: "Log out", restart: "Restart", off: "Shut down",
    more: "Arrow", spacer: "Space", spacer2: "Space 2", divider: "Line", divider2: "Line 2"
}
var ICONS = {
    start: "apps", workspaces: "view_carousel", apps: "grid_view", pill: "pill", media: "album", lyrics: "lyrics", wave: "graphic_eq", cpu: "memory", memory: "memory_alt",
    gpu: "videogame_asset", temp: "thermometer", disk: "hard_drive", net: "swap_vert", status: "signal_cellular_alt", network: "wifi", bluetooth: "bluetooth", volume: "volume_up", mic: "mic",
    brightness: "brightness_medium", battery: "battery_horiz_075", clock: "schedule", weather: "partly_cloudy_day", claude: "data_usage", more: "chevron_left", title: "title", tray: "inbox", keyboard: "keyboard",
    notifications: "notifications", todo: "checklist", shelf: "inventory_2", companion: "motion_photos_on", locks: "keyboard_capslock", privacy: "privacy_tip", updates: "deployed_code_update", power: "power_settings_new", spacer: "space_bar", spacer2: "space_bar", divider: "horizontal_rule", divider2: "horizontal_rule",
    control: "tune", clipboard: "content_paste", capture: "screenshot_region", wallpaper: "wallpaper", emoji: "mood", pick: "colorize", record: "radio_button_checked", dark: "dark_mode", night: "nightlight", awake: "coffee", quiet: "notifications_off", focus: "adjust", profile: "speed", settings: "settings", lock: "lock", sleep: "bedtime", logout: "logout", restart: "restart_alt", off: "power_settings_new"
}
/// These are one button each: what it shows and does is in core/Acts.qml.
var BUTTONS = ["control", "clipboard", "capture", "wallpaper", "emoji", "pick", "record", "dark", "night", "awake", "quiet", "focus", "profile", "settings", "lock", "sleep", "logout", "restart", "off"]
var LOADS = ["cpu", "memory", "gpu", "temp", "disk"]
BUTTONS.forEach(function (n) { DEFAULTS.mod[n] = {} })
/// The file that draws a module.
function file(name) {
    return name.indexOf("custom:") === 0 ? "custom" : BUTTONS.indexOf(name) >= 0 ? "button" : LOADS.indexOf(name) >= 0 ? "load" : name.replace(/2$/, "")
}
/// Modules that belong together share a colour, on the bar and in the panels.
var FAMILY = {
    cpu: "machine", memory: "machine", gpu: "machine", temp: "machine", disk: "machine", updates: "machine",
    net: "link", network: "link", bluetooth: "link", volume: "sound", mic: "sound", media: "sound", lyrics: "sound", wave: "sound",
    battery: "good", profile: "good", todo: "good", weather: "warm", brightness: "warm", night: "warm", awake: "warm", dark: "warm", record: "bad", privacy: "bad"
}

// [background, text, accent, good, warn, bad]
var PALETTES = {
    baaaar: { dark: ["#1d1930", "#fbf5e6", "#ffc933", "#7ad3a0", "#ff9d5c", "#ff6b6b"], light: ["#fff9ea", "#2b2540", "#8a5f00", "#1a7a44", "#a84e00", "#c02a35"] },
    catppuccin: { dark: ["#1e1e2e", "#cdd6f4", "#cba6f7", "#a6e3a1", "#f9e2af", "#f38ba8"], light: ["#eff1f5", "#4c4f69", "#8839ef", "#40a02b", "#df8e1d", "#d20f39"] },
    gruvbox: { dark: ["#282828", "#ebdbb2", "#fabd2f", "#b8bb26", "#fe8019", "#fb4934"], light: ["#fbf1c7", "#3c3836", "#b57614", "#79740e", "#af3a03", "#9d0006"] },
    nord: { dark: ["#2e3440", "#eceff4", "#88c0d0", "#a3be8c", "#ebcb8b", "#d0737d"], light: ["#eceff4", "#2e3440", "#5e81ac", "#5d7d45", "#a3701c", "#bf616a"] },
    "rose pine": { dark: ["#191724", "#e0def4", "#ebbcba", "#9ccfd8", "#f6c177", "#eb6f92"], light: ["#faf4ed", "#575279", "#b4637a", "#56949f", "#b97312", "#b4637a"] },
    "tokyo night": { dark: ["#1a1b26", "#c0caf5", "#7aa2f7", "#9ece6a", "#e0af68", "#f7768e"], light: ["#e1e2e7", "#343b58", "#2e7de9", "#587539", "#8c6c3e", "#c64343"] },
    everforest: { dark: ["#272e33", "#d3c6aa", "#a7c080", "#a7c080", "#dbbc7f", "#e67e80"], light: ["#fdf6e3", "#5c6a72", "#6b8000", "#6b8000", "#b98600", "#d9403d"] },
    dracula: { dark: ["#282a36", "#f8f8f2", "#bd93f9", "#50fa7b", "#ffb86c", "#ff5555"], light: ["#f5f4fa", "#282a36", "#7c4ddb", "#1f8f45", "#a85c00", "#cc2f2f"] },
    ink: { dark: ["#0c0c0d", "#ededee", "#ededee", "#7fd18b", "#e6b450", "#ef6b6b"], light: ["#fafafa", "#17171a", "#17171a", "#1c7a34", "#985b00", "#c02626"] }
}

// Whole looks in one click. Each names the same keys, so any one replaces any other completely.
function look(bar, look, magnify, size) {
    return { bar: bar, look: look, motion: { magnify: magnify }, mod: { apps: { size: size } } }
}
var LOOKS = {
    Dock: look({ join: "bar", align: "packed", capsules: false, ends: 0, height: 52, gap: 2, part: 14, margin: 8, padding: 10 }, { fill: "glass", opacity: 0.66, radius: 18, panelRadius: 20, border: 1, shadow: 0.55, sheen: 0.6, grain: 0, badge: "none", colour: "duo" }, 0, 34),
    Islands: look({ join: "islands", align: "centred", capsules: false, ends: 0, height: 42, gap: 6, part: 6, margin: 8, padding: 13 }, { fill: "glass", opacity: 0.7, radius: 14, panelRadius: 18, border: 1, shadow: 0.45, sheen: 0.55, grain: 0, badge: "none", colour: "duo" }, 0, 28),
    Groups: look({ join: "groups", align: "spread", capsules: false, ends: 0, height: 44, gap: 2, part: 8, margin: 8, padding: 10 }, { fill: "glass", opacity: 0.7, radius: 15, panelRadius: 18, border: 1, shadow: 0.45, sheen: 0.55, grain: 0, badge: "none", colour: "duo" }, 0, 29),
    Capsules: look({ join: "bar", align: "spread", capsules: true, ends: 0, height: 46, gap: 5, part: 8, margin: 8, padding: 11 }, { fill: "glass", opacity: 0.66, radius: 15, panelRadius: 18, border: 1, shadow: 0.45, sheen: 0.5, grain: 0, badge: "none", colour: "duo" }, 0, 26),
    Strip: look({ join: "bar", align: "spread", capsules: false, ends: 0, height: 36, gap: 2, part: 10, margin: 0, padding: 10 }, { fill: "solid", opacity: 1, radius: 0, panelRadius: 14, border: 0, shadow: 0, sheen: 0, grain: 0, badge: "none", colour: "duo" }, 0, 24),
    Bare: look({ join: "islands", align: "spread", capsules: false, ends: 0, height: 36, gap: 4, part: 8, margin: 4, padding: 8 }, { fill: "none", opacity: 0, radius: 10, panelRadius: 16, border: 0, shadow: 0, sheen: 0, grain: 0, badge: "none", colour: "duo" }, 0, 24),
    Outline: look({ join: "islands", align: "spread", capsules: false, ends: 0, height: 38, gap: 6, part: 8, margin: 8, padding: 12 }, { fill: "outline", opacity: 0.5, radius: 10, panelRadius: 14, border: 1, shadow: 0, sheen: 0, grain: 0, badge: "none", colour: "accent" }, 0, 24),
    Colour: look({ join: "islands", align: "centred", capsules: false, ends: 0, height: 44, gap: 7, part: 7, margin: 9, padding: 9 }, { fill: "glass", opacity: 0.72, radius: 15, panelRadius: 20, border: 1, shadow: 0.5, sheen: 0.6, grain: 0.3, badge: "solid", colour: "family" }, 0.3, 30)
}
var ABOUT = {
    Islands: "Each thing on its own", Capsules: "One bar, a capsule for each thing", Colour: "Icons on coloured tiles, a little livelier", Groups: "Three pieces, out to the sides",
    Strip: "Edge to edge, solid", Dock: "Large icons, low and wide", Outline: "Lines in your accent", Bare: "Only what matters, no surface"
}

// The settings window is built from this. `m`: shown when that module is selected on the Layout page.
// o: one of these, r: a range, c: a colour, t: words, many: any of these, none of them: on or off.
var OPTIONS = [
    { p: "Style", k: "look.fill", l: "Surface", o: ["glass", "solid", "outline", "none"] },
    { p: "Style", k: "look.opacity", l: "Opacity", r: [0, 1, 0.02] },
    { p: "Style", k: "look.blur", l: "Blur what is behind" },
    { p: "Style", k: "look.sheen", l: "Light on the glass", r: [0, 1, 0.05] },
    { p: "Style", k: "look.grain", l: "Grain", r: [0, 1, 0.05] },
    { p: "Style", k: "look.badge", l: "Behind icons", o: [["none", "Nothing"], ["soft", "A tint"], ["solid", "A tile"]] },
    { p: "Style", k: "look.radius", l: "Corners", r: [0, 30, 1] },
    { p: "Style", k: "look.panelRadius", l: "Panel corners", r: [0, 36, 1] },
    { p: "Style", k: "look.border", l: "Border", r: [0, 4, 1] },
    { p: "Style", k: "look.shadow", l: "Shadow", r: [0, 1, 0.05] },
    { p: "Style", k: "look.hero", l: "Top of the home panel", o: ["sky", "wallpaper", "plain"] },
    { p: "Style", k: "look.font", l: "Font", t: "System font" },
    { p: "Style", k: "look.appIcons", l: "App icon set (after the next login)", t: "That of the system" },
    { p: "Style", k: "look.weight", l: "Text weight", r: [400, 800, 100] },
    { p: "Style", k: "look.icons", l: "Icons", o: ["outlined", "rounded", "sharp"] },
    { p: "Style", k: "look.filled", l: "Filled icons" },
    { p: "Style", k: "look.stroke", l: "Icon weight", r: [200, 700, 50] },
    { p: "Colour", k: "look.theme", l: "Theme", o: ["auto", "dark", "light"] },
    { p: "Colour", k: "look.black", l: "Pure black when dark" },
    { p: "Colour", k: "look.colour", l: "Icon colour", o: [["duo", "Plain, accent when on"], ["mono", "Plain"], ["accent", "Accent"], ["family", "By what they do"]] },
    { p: "Colour", k: "look.palette", l: "Palette", o: ["wallpaper"].concat(Object.keys(PALETTES), ["custom"]) },
    { p: "Colour", k: "look.wallpaper", l: "Wallpaper file", t: "Found by itself", when: ["look.palette", "wallpaper"] },
    { p: "Colour", k: "look.accent", l: "Accent", c: true, when: ["look.palette", "custom"] },
    { p: "Colour", k: "look.background", l: "Background", c: true, when: ["look.palette", "custom"] },
    { p: "Colour", k: "look.text", l: "Text", c: true, when: ["look.palette", "custom"] },
    { p: "Layout", k: "bar.edge", l: "Edge", o: ["bottom", "top"] },
    { p: "Layout", k: "bar.join", l: "Shape", o: ["islands", "groups", "bar"] },
    { p: "Layout", k: "bar.capsules", l: "Capsules inside" },
    { p: "Layout", k: "bar.align", l: "Arrangement", o: ["centred", "packed", "spread"] },
    { p: "Size", k: "bar.scale", l: "Scale", r: [0.7, 1.6, 0.05] },
    { p: "Size", k: "bar.height", l: "Height", r: [28, 64, 1] },
    { p: "Size", k: "bar.gap", l: "Gap", r: [0, 24, 1] },
    { p: "Size", k: "bar.part", l: "Gap between the three parts", r: [0, 60, 1] },
    { p: "Size", k: "bar.margin", l: "Distance from the edge", r: [0, 24, 1] },
    { p: "Size", k: "bar.ends", l: "Shorter at both ends", r: [0, 400, 4] },
    { p: "Size", k: "bar.padding", l: "Padding", r: [4, 24, 1] },
    { p: "Size", k: "bar.hide", l: "Hide", o: ["never", "auto"] },
    { p: "Motion", k: "motion.on", l: "Animations" },
    { p: "Motion", k: "motion.speed", l: "Speed", r: [0.5, 2, 0.05] },
    { p: "Motion", k: "motion.bounce", l: "Bounce", r: [0, 2, 0.1] },
    { p: "Motion", k: "motion.magnify", l: "Icons grow under the pointer", r: [0, 0.8, 0.05] },
    { p: "Motion", k: "motion.unfold", l: "Unfold sliders and buttons under the pointer" },
    { p: "System", k: "quick.tiles", l: "Tiles in quick settings", many: ["dark", "awake", "night", "quiet", "mute", "focus", "look", "region", "screen", "window", "edit", "words", "record", "pick", "clipboard", "wallpaper", "shuffle", "emoji", "lock", "sleep", "hibernate", "logout", "restart", "off"] },
    { p: "System", k: "power.items", l: "Power options, wherever they are shown", many: ["lock", "sleep", "hibernate", "logout", "restart", "off"] },
    { p: "System", k: "services.notifications", l: "Show notifications", o: ["auto", "on", "off"] },
    { p: "System", k: "services.clipboard", l: "Remember what was copied" },
    { p: "System", k: "services.time", l: "Count screen time (stays here)" },
    { p: "System", k: "services.night", l: "Night light", o: [["off", "By hand"], ["sun", "Sunset to sunrise"]] },
    { p: "System", k: "services.warmth", l: "Night light warmth", r: [2500, 6000, 100] },
    { p: "System", k: "services.wallpapers", l: "Wallpaper folder", t: "~/Pictures/Wallpapers" },
    { p: "System", k: "services.shots", l: "Screenshot folder", t: "~/Pictures/Screenshots" },
    { p: "System", k: "services.ignore", l: "Players to ignore", t: "chromium, vlc" },
    { p: "System", k: "services.weekStart", l: "Week starts on", o: [[1, "Monday"], [0, "Sunday"], [6, "Saturday"]] },
    { p: "System", k: "services.lock", l: "Lock command", t: "loginctl lock-session" },
    { p: "System", k: "services.search", l: "Web search", t: "https://duckduckgo.com/?q=" },
    { m: "start", k: "mod.start.icon", l: "Icon", t: "Four squares, or a Material Symbols name" },
    { m: "workspaces", k: "mod.workspaces.style", l: "Style", o: ["numbers", "dots", "lines", "apps"] },
    { m: "workspaces", k: "mod.workspaces.empty", l: "Show empty ones" },
    { m: "apps", k: "mod.apps.size", l: "Icon size", r: [16, 44, 1] },
    { m: "apps", k: "mod.apps.plate", l: "All icons on the same tile" },
    { m: "apps", k: "mod.apps.mark", l: "Open mark", o: ["dash", "dot", "glow", "none"] },
    { m: "apps", k: "mod.apps.here", l: "Only this screen" },
    { m: "pill", k: "mod.pill.idle", l: "At rest", o: [["none", "Nothing"], ["greeting", "Greeting"], ["clock", "Clock"], ["dot", "Dot"]] },
    { m: "pill", k: "mod.pill.name", l: "Your name", t: "From your account" },
    { m: "pill", k: "mod.pill.volume", l: "Show volume and brightness" },
    { m: "pill", k: "mod.pill.wave", l: "Sound wave (draws all the time, so it costs power)" },
    { m: "pill", k: "mod.pill.lyrics", l: "Lyrics (sends song names to lrclib.net)" },
    { m: "pill", k: "mod.pill.width", l: "Width of the song", r: [120, 400, 10] },
    { m: "media", k: "mod.media.title", l: "Title" },
    { m: "media", k: "mod.media.width", l: "Width of the title", r: [60, 400, 10] },
    { m: "media", k: "mod.media.hide", l: "Hide without music" },
    { m: "lyrics", k: "mod.lyrics.karaoke", l: "Karaoke" },
    { m: "lyrics", k: "mod.lyrics.chunk", l: "Longest line, in letters", r: [12, 80, 2] },
    { m: "lyrics", k: "mod.lyrics.width", l: "Width", r: [100, 500, 10] },
    { m: "lyrics", k: "mod.lyrics.hide", l: "Hide a song without lyrics" },
    { m: "wave", k: "mod.wave.bars", l: "Bars", r: [4, 12, 1] },
    { m: "wave", k: "mod.wave.width", l: "Width", r: [30, 200, 5] },
    { m: "wave", k: "mod.wave.idle", l: "Stay when it is silent" },
    { m: "cpu", k: "mod.cpu.graph", l: "Graph", o: ["line", "bars", "ring", "none"] },
    { m: "cpu", k: "mod.cpu.text", l: "Number" },
    { m: "memory", k: "mod.memory.graph", l: "Graph", o: ["line", "bars", "ring", "none"] },
    { m: "memory", k: "mod.memory.text", l: "Number" },
    { m: "memory", k: "mod.memory.amount", l: "Gigabytes" },
    { m: "gpu", k: "mod.gpu.graph", l: "Graph", o: ["line", "bars", "ring", "none"] },
    { m: "gpu", k: "mod.gpu.text", l: "Number" },
    { m: "temp", k: "mod.temp.graph", l: "Graph", o: ["line", "bars", "ring", "none"] },
    { m: "temp", k: "mod.temp.text", l: "Number" },
    { m: "disk", k: "mod.disk.graph", l: "Graph", o: ["ring", "none"] },
    { m: "disk", k: "mod.disk.text", l: "Number" },
    { m: "disk", k: "mod.disk.path", l: "Folder on that disk", t: "/" },
    { m: "net", k: "mod.net.graph", l: "Graph", o: ["line", "bars", "none"] },
    { m: "net", k: "mod.net.text", l: "Numbers" },
    { m: "status", k: "mod.status.percent", l: "Battery percent" },
    { m: "network", k: "mod.network.name", l: "Name" },
    { m: "network", k: "mod.network.width", l: "Longest name", r: [40, 300, 10] },
    { m: "bluetooth", k: "mod.bluetooth.name", l: "Name of what is connected" },
    { m: "volume", k: "mod.volume.percent", l: "Percent" },
    { m: "mic", k: "mod.mic.percent", l: "Percent" },
    { m: "brightness", k: "mod.brightness.percent", l: "Percent" },
    { m: "battery", k: "mod.battery.look", l: "Look", o: ["shape", "icon", "ring"] },
    { m: "battery", k: "mod.battery.percent", l: "Percent" },
    { m: "battery", k: "mod.battery.low", l: "Warn below", r: [5, 50, 5] },
    { m: "clock", k: "mod.clock.time", l: "Time format", t: "HH:mm" },
    { m: "clock", k: "mod.clock.date", l: "Date format", t: "None" },
    { m: "clock", k: "mod.clock.roll", l: "Digits roll" },
    { m: "weather", k: "mod.weather.place", l: "Town (asks open-meteo.com)", t: "Type a town" },
    { m: "weather", k: "mod.weather.units", l: "Units", o: ["celsius", "fahrenheit"] },
    { m: "weather", k: "mod.weather.words", l: "Say it in words" },
    { m: "claude", k: "mod.claude.graph", l: "Graph", o: ["icon", "rings", "none"] },
    { m: "claude", k: "mod.claude.text", l: "Number" },
    { m: "claude", k: "mod.claude.count", l: "Count what is", o: ["used", "left"] },
    { m: "title", k: "mod.title.width", l: "Longest", r: [80, 600, 10] },
    { m: "keyboard", k: "mod.keyboard.labels", l: "Labels, in order", t: "US, IR" },
    { m: "tray", k: "mod.tray.plain", l: "In one colour" },
    { m: "notifications", k: "mod.notifications.hide", l: "Hide when there are none" },
    { m: "locks", k: "mod.locks.always", l: "Show when off" },
    { m: "updates", k: "mod.updates.hours", l: "Look every … hours", r: [1, 24, 1] },
    { m: "updates", k: "mod.updates.hide", l: "Hide when there are none" },
    { m: "shelf", k: "mod.shelf.count", l: "Number of things" },
    { m: "shelf", k: "mod.shelf.hide", l: "Hide when it is empty" },
    { m: "shelf", k: "mod.shelf.copy", l: "Keep a copy, not only the place" },
    { m: "shelf", k: "mod.shelf.stay", l: "Things stay after they are taken out" },
    { m: "companion", k: "mod.companion.name", l: "Name", t: "Baa" },
    { m: "companion", k: "mod.companion.mark", l: "Mark", o: [["sheep", "Sheep"], ["ring", "Ring"], ["dot", "Dot"], ["bars", "Bars"]] },
    { m: "companion", k: "mod.companion.words", l: "Says what is going on" },
    { m: "companion", k: "mod.companion.talk", l: "Speaks up by itself" },
    { m: "companion", k: "mod.companion.agents", l: "Watches coding agents" },
    { m: "companion", k: "mod.companion.limits", l: "Warns at this % of a limit", r: [50, 100, 5] },
    { m: "companion", k: "mod.companion.brain", l: "Answers come from", o: [["claude", "Claude Code"], ["local", "Local model"], ["none", "Nowhere"]] },
    { m: "companion", k: "mod.companion.model", l: "Model", o: [["claude-haiku-5-5", "Haiku"], ["claude-sonnet-5-6", "Sonnet"], ["claude-opus-5-6", "Opus"], ["claude-fable-5-2", "Fable"]], when: ["mod.companion.brain", "claude"] },
    { m: "companion", k: "mod.companion.effort", l: "Thinks this hard", o: ["low", "medium", "high"], when: ["mod.companion.brain", "claude"] },
    { m: "companion", k: "mod.companion.web", l: "May search the web", when: ["mod.companion.brain", "claude"] },
    { m: "companion", k: "mod.companion.url", l: "Address (OpenAI style)", t: "http://127.0.0.1:8080", when: ["mod.companion.brain", "local"] },
    { m: "companion", k: "mod.companion.start", l: "Command that starts it", t: "None", when: ["mod.companion.brain", "local"] },
    { m: "companion", k: "mod.companion.knows", l: "Is told about the computer" },
    { m: "companion", k: "mod.companion.does", l: "May change the bar" },
    { m: "companion", k: "mod.companion.about", l: "How it should answer", t: "Short, in my language" },
    { m: "spacer", k: "mod.spacer.width", l: "Width", r: [2, 200, 2] },
    { m: "spacer2", k: "mod.spacer2.width", l: "Width", r: [2, 200, 2] }
]
var GESTURES = [["left", "Click runs"], ["middle", "Middle click runs"], ["right", "Right click runs"], ["up", "Wheel up runs"], ["down", "Wheel down runs"]]

// ── Settings ──
function plain(v) { return v !== null && typeof v === "object" && !Array.isArray(v) }
/// `over` on top of `base`. A value of the wrong type falls back alone.
function merge(base, over) {
    if (!plain(over)) return base
    var out = {}
    for (var k in base) out[k] = base[k]
    for (var j in over) {
        if (!(j in base)) out[j] = over[j]
        else if (plain(base[j])) out[j] = merge(base[j], over[j])
        else if (typeof over[j] === typeof base[j] && Array.isArray(over[j]) === Array.isArray(base[j])) out[j] = over[j]
    }
    return out
}
function get(o, path) { return path.split(".").reduce(function (a, k) { return a === undefined || a === null ? undefined : a[k] }, o) }
/// A copy of `o` with `path` set; the original stays as it was.
function put(o, path, v) {
    var i = path.indexOf("."), k = i < 0 ? path : path.slice(0, i), out = {}
    for (var j in o) out[j] = o[j]
    out[k] = i < 0 ? v : put(plain(out[k]) ? out[k] : {}, path.slice(i + 1), v)
    return out
}

// ── Motion ──
/// One exact step of a damped spring, so it is the same at 60 and at 165 Hz. Returns [position, velocity].
function spring(x, v, to, w, z, t) {
    var d = x - to
    if (z >= 0.999) {
        var c = v + w * d, e = Math.exp(-w * t)
        return [to + (d + c * t) * e, (c - w * (d + c * t)) * e]
    }
    var wd = w * Math.sqrt(1 - z * z), f = Math.exp(-z * w * t), b = (v + z * w * d) / wd, s = Math.sin(wd * t), k = Math.cos(wd * t)
    var p = f * (d * k + b * s)
    return [to + p, -z * w * p + f * wd * (b * k - d * s)]
}

// ── Layout ──
/// Where each module goes. `zones`: three lists of names, `want`: width by name (0 = not shown).
function place(zones, want, W, gap, margin, align, part) {
    if (part === undefined) part = gap      // between the three zones
    var out = {}, z = zones.map(function (names) { return names.filter(function (n) { return want[n] > 0 }) })
    var size = z.map(function (names) { return names.reduce(function (a, n) { return a + want[n] }, 0) + Math.max(0, names.length - 1) * gap })
    var lead = size[0] ? size[0] + part : 0, tail = size[2] ? size[2] + part : 0, all = lead + size[1] + tail
    if (!size[1]) all = Math.max(0, all - part)
    var at
    if (align === "spread" && all <= W - margin * 2) {
        var c = Math.min(Math.max((W - size[1]) / 2, margin + lead), W - margin - tail - size[1])
        at = [margin, c, W - margin - size[2]]
    } else {
        var start = (W - all) / 2
        // The middle stays in the middle of the screen for as long as both sides fit.
        if (align === "centred" && size[1]) start = Math.min(Math.max((W - size[1]) / 2 - lead, margin), Math.max(margin, W - margin - all))
        at = [start, start + lead, start + lead + (size[1] ? size[1] + part : 0)]
    }
    z.forEach(function (names, i) {
        var x = at[i]
        names.forEach(function (n) { out[n] = Math.round(x); x += want[n] + gap })
    })
    return out
}

/// The same places, with the island under the pointer kept at `held.x`. What stands with it moves along, as far as there is room.
function hold(xs, want, zones, align, held, W) {
    if (!held || xs[held.name] === undefined) return xs
    var near = align === "spread" ? zones.filter(function (z) { return z.includes(held.name) }) : zones
    var all = [].concat.apply([], near).filter(function (n) { return xs[n] !== undefined }), out = Object.assign({}, xs)
    var left = Math.min.apply(null, all.map(function (n) { return xs[n] })), right = Math.max.apply(null, all.map(function (n) { return xs[n] + want[n] }))
    var by = Math.max(-left, Math.min(W - right, held.x - xs[held.name]))
    all.forEach(function (n) { out[n] += by })
    return out
}

// ── Apps ──
/// Pinned apps first, then the others in the order they were opened. `key` turns an app id into the name its launcher has.
function tasks(windows, pinned, key) {
    var by = {}, order = []
    pinned.forEach(function (p) { if (!by[p]) { by[p] = []; order.push(p) } })
    windows.forEach(function (w) {
        var k = key(w.app)
        if (!by[k]) { by[k] = []; order.push(k) }
        by[k].push(w)
    })
    return { order: order, by: by }
}
/// How well a name answers a query; 0 is not at all.
function score(query, name, more) {
    var q = query.toLowerCase().trim(), n = name.toLowerCase()
    if (!q) return 1
    if (n === q) return 100
    if (n.indexOf(q) === 0) return 80
    if (n.split(/[\s\-_.]+/).some(function (w) { return w.indexOf(q) === 0 })) return 60
    if (n.indexOf(q) >= 0) return 40
    if ((more || "").toLowerCase().indexOf(q) >= 0) return 20
    var i = 0
    for (var j = 0; j < n.length && i < q.length; j++) if (n[j] === q[i]) i++
    return q.length > 2 && i === q.length ? 5 : 0
}
/// The value of a sum, or null if the text is not one. Only digits and operators ever reach the evaluator.
function calc(text) {
    var t = text.replace(/\s/g, "").replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/").replace(/\^/g, "**")
    if (!/^[\d.+\-*\/%()]+$/.test(t) || !/\d[+\-*\/%)]+.*\d/.test(t)) return null
    try {
        var v = Function("return (" + t + ")")()
        return typeof v === "number" && isFinite(v) ? Math.round(v * 1e10) / 1e10 : null
    } catch (e) { return null }
}

var UNITS = {
    length: { mm: 0.001, cm: 0.01, m: 1, km: 1000, in: 0.0254, inch: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344, miles: 1609.344 },
    mass: { mg: 1e-6, g: 0.001, kg: 1, oz: 0.028349523125, lb: 0.45359237, lbs: 0.45359237 },
    data: { b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824 },
    volume: { ml: 0.001, l: 1, cup: 0.2365882365, gal: 3.785411784, pt: 0.473176473 },
    speed: { "km/h": 1, kmh: 1, mph: 1.609344, "m/s": 3.6, kn: 1.852 },
    time: { s: 1, min: 60, h: 3600, days: 86400, weeks: 604800 }
}
/// "5 km in mi" -> "3.10686 mi"; null if it is not that.
function convert(text) {
    var m = /^(-?\d+(?:[.,]\d+)?)\s*([a-z\/°]+)\s+(?:in|to|as)\s+([a-z\/°]+)$/.exec(text.toLowerCase().trim())
    if (!m) return null
    var v = +m[1].replace(",", "."), a = m[2].replace("°", ""), b = m[3].replace("°", "")
    var T = { c: [1, 0], f: [5 / 9, -32], k: [1, -273.15] }
    var has = function (o, k) { return Object.prototype.hasOwnProperty.call(o, k) }
    if (has(T, a) && has(T, b) && a !== b) return +(((v + T[a][1]) * T[a][0]) / T[b][0] - T[b][1]).toFixed(2) + " °" + b.toUpperCase()
    for (var u in UNITS) if (has(UNITS[u], a) && has(UNITS[u], b)) return +(v * UNITS[u][a] / UNITS[u][b]).toPrecision(6) + " " + b
    return null
}

// ── Words ──
function bytes(n) {
    var u = ["B", "KB", "MB", "GB", "TB"], i = 0
    while (n >= 1000 && i < 4) { n /= 1024; i++ }
    return (i < 2 || n >= 100 ? Math.round(n) : n.toFixed(1)) + " " + u[i]
}
function percent(v) { return Math.round(Math.min(1, Math.max(0, v || 0)) * 100) + "%" }
function two(n) { return (n < 10 ? "0" : "") + n }
function countdown(s) {
    s = Math.max(0, Math.floor(s))
    var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
    return (h ? h + ":" + two(m) : m) + ":" + two(s % 60)
}
function span(s) {
    var m = Math.max(0, Math.round(s / 60)), d = Math.floor(m / 1440), h = Math.floor(m / 60) % 24
    return d ? d + "d " + h + "h" : h ? h + "h " + m % 60 + "m" : m + "m"
}
/// "1h 30", "90", "2.5h", "45s" -> seconds; 0 if it is not a time.
function duration(text) {
    var t = text.toLowerCase().trim(), m = /^(?:(\d+(?:\.\d+)?)\s*h[a-z]*)?\s*(?:(\d+(?:\.\d+)?)\s*(m[a-z]*|s[a-z]*)?)?$/.exec(t)
    if (!t || !m) return 0
    return Math.min(86400, Math.round((m[1] || 0) * 3600 + (m[2] || 0) * (m[3] && m[3][0] === "s" ? 1 : 60)))
}
function greeting(hour, name) {
    var hi = hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : hour < 23 ? "Good evening" : "Good night"
    return name ? hi + ", " + name : hi
}
/// WMO weather code -> [icon, words].
function sky(code, day) {
    if (code === 0) return [day ? "clear_day" : "clear_night", "Clear"]
    if (code <= 2) return [day ? "partly_cloudy_day" : "partly_cloudy_night", "Partly cloudy"]
    if (code === 3) return ["cloud", "Cloudy"]
    if (code <= 48) return ["foggy", "Fog"]
    if (code <= 57) return ["rainy_light", "Drizzle"]
    if (code <= 67 || (code >= 80 && code <= 82)) return ["rainy", "Rain"]
    if (code <= 77 || code === 85 || code === 86) return ["weather_snowy", "Snow"]
    return ["thunderstorm", "Storm"]
}

// ── Lyrics ──
function lrc(text) {
    var out = []
    ;(text || "").split("\n").forEach(function (line) {
        var words = line.replace(/\[[^\]]*\]/g, "").trim(), re = /\[(\d+):(\d+(?:\.\d+)?)\]/g, m
        while ((m = re.exec(line))) out.push({ t: +m[1] * 60 + +m[2], s: words })
    })
    return out.sort(function (a, b) { return a.t - b.t })
}
function lineAt(lines, t) {
    var s = ""
    for (var i = 0; i < lines.length && lines[i].t <= t; i++) s = lines[i].s
    return s
}
/// What is being sung at `t`: the words (long lines come in pieces of at most `max` letters) and how much of them is over.
function sing(lines, t, max) {
    var i = -1
    while (i + 1 < lines.length && lines[i + 1].t <= t) i++
    if (i < 0 || !lines[i].s) return { s: "", sung: 0 }
    var words = lines[i].s.split(/\s+/), bits = [], bit = ""
    words.forEach(function (w) { if (bit && (bit + " " + w).length > max) { bits.push(bit); bit = w } else bit = bit ? bit + " " + w : w })
    bits.push(bit)
    var all = lines[i].s.length, next = i + 1 < lines.length ? lines[i + 1].t : lines[i].t + 6
    // Nobody sings slower than this; the rest of the time is music.
    var long = Math.max(0.4, Math.min(next - lines[i].t, 1 + all * 0.16)), at = Math.min(0.9999, (t - lines[i].t) / long) * bits.join("").length, seen = 0
    for (var j = 0; j < bits.length; j++) {
        if (at < seen + bits[j].length) { var end = bits[j].indexOf(" ", Math.floor(at - seen)); return { s: bits[j], sung: end < 0 ? bits[j].length : end } }
        seen += bits[j].length
    }
    return { s: bits[bits.length - 1], sung: bits[bits.length - 1].length }
}
/// A video title without what is not part of the song's name.
function song(title) { return title.replace(/\s*[\(\[][^)\]]*(official|video|audio|lyric|remaster|visuali[sz]er|feat|ft\.|hd|4k)[^)\]]*[\)\]]/gi, "").trim() }

// ── Colour ──
/// Of a wallpaper's colours ({h,s,l}, 0..1), the one that reads most as a colour, made fit to be an accent.
function accent(colors) {
    var best = null, most = 0.06
    colors.forEach(function (c) {
        var k = c.s * Math.pow(1 - Math.abs(2 * c.l - 1), 0.7)
        if (k > most) { most = k; best = c }
    })
    return best && { h: best.h, s: Math.min(0.85, Math.max(0.5, best.s)), l: Math.min(0.72, Math.max(0.62, best.l)) }
}

// ── Calendar ──
/// Whole weeks covering the month (or just the week) of `day`. `first`: 0 = Sunday.
function weeks(day, first, month) {
    var from = month ? new Date(day.getFullYear(), day.getMonth(), 1) : new Date(day.getFullYear(), day.getMonth(), day.getDate())
    from.setDate(from.getDate() - (from.getDay() - first + 7) % 7)
    var out = []
    do {
        for (var i = 0; i < 7; i++) { out.push(new Date(from)); from.setDate(from.getDate() + 1) }
    } while (month && from.getMonth() === day.getMonth())
    return out
}

// ── Apps ──
var GROUPS = [["Games", "sports_esports", "Game"], ["Development", "code", "Development IDE"], ["Internet", "public", "Network WebBrowser Email Chat InstantMessaging"], ["Office", "description", "Office"],
    ["Graphics", "brush", "Graphics Photography"], ["Media", "movie", "AudioVideo Audio Video"], ["Science", "school", "Education Science"], ["System", "settings_applications", "Settings System"], ["Tools", "handyman", "Utility"], ["Other", "category", ""]]
/// The group of an app from the categories in its desktop file: the first of ours that has one of them.
function group(categories) {
    for (var i = 0; i < GROUPS.length - 1; i++) { var ours = GROUPS[i][2].split(" "); for (var j = 0; j < categories.length; j++) if (ours.indexOf(categories[j]) >= 0) return GROUPS[i][0] }
    return "Other"
}

// ── Coding agents ──
var DEEDS = { Bash: "Running", Edit: "Editing", MultiEdit: "Editing", Write: "Writing", NotebookEdit: "Editing", Read: "Reading", Grep: "Searching", Glob: "Searching", WebFetch: "Reading", WebSearch: "Looking up", Task: "Handing over", Agent: "Handing over", apply_patch: "Editing", shell: "Running" }
/// What a tool call does, in a few words.
function deed(tool, target) { return ((DEEDS[tool] || plainly(tool)) + " " + String(target || "").replace(/\s+/g, " ")).trim().slice(0, 160) }
function plainly(tool) { return String(tool || "").replace(/^mcp__(.+?)__/, "").replace(/_/g, " ") }
/// What it asks to be allowed.
function wish(tool) {
    return { Bash: "wants to run a command", shell: "wants to run a command", Edit: "wants to change a file", MultiEdit: "wants to change a file", Write: "wants to write a file", NotebookEdit: "wants to change a file", apply_patch: "wants to change files",
        WebFetch: "wants to open a page", WebSearch: "wants to search the web", ExitPlanMode: "has a plan for you", AskUserQuestion: "has a question" }[tool] || "wants to use " + (plainly(tool) || "a tool")
}
/// An answer with its web links made clickable, each with the site it really goes to. Everything else stays plain text.
function linked(text) {
    const safe = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/ {2}/g, " &nbsp;").replace(/\n/g, "<br>")
    const host = u => u.replace(/^https?:\/\/([^\/?#]*@)?(www\.)?/i, "").split(/[\/?#]/)[0]
    const links = /\[([^\]\n]+)\]\((https?:\/\/[^\s)]+)\)|https?:\/\/[^\s<>")\]]*[^\s<>")\].,;:!?]/gi
    let out = "", at = 0, m
    text = String(text)
    while ((m = links.exec(text))) {
        const url = m[2] || m[0], site = host(url), name = m[1] || site
        out += safe(text.slice(at, m.index)) + '<a href="' + safe(url) + '">' + safe(name) + "</a>" + (name.includes(site) ? "" : " (" + safe(site) + ")")
        at = m.index + m[0].length
    }
    return out + safe(text.slice(at))
}
/// What a tool was given, without the names its parts have in code.
function spoken(full) { return full.replace(/^file_path: /m, "").replace(/^old_string: /m, "\nBefore\n").replace(/^new_string: /m, "\nAfter\n").replace(/^content: /m, "\n").replace(/^replace_all: (true|false)$/im, function (_, v) { return /true/i.test(v) ? "\nEverywhere in the file" : "" }).trim() }
/// One message of agents/emba-hook applied to the sessions known so far. Gives a new map; the old one stays as it was.
function heard(map, m, now) {
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(m.sid || "")) return map
    var out = {}, was = map[m.sid] || {}
    for (var k in map) out[k] = map[k]
    if (m.ev === "SessionEnd") { delete out[m.sid]; return out }
    var s = { sid: m.sid, agent: m.agent || was.agent || "claude", cwd: m.cwd || was.cwd || "", pid: was.pid || m.pid || 0, state: was.state || "idle", task: was.task || "", doing: was.doing || "", text: was.text || "", since: was.since || now, ts: now }
    if (m.ev === "UserPromptSubmit") { s.state = "working"; s.task = String(m.target || "").split("\n")[0].slice(0, 200); s.doing = ""; s.text = ""; s.since = now }
    else if (m.ev === "PreToolUse") { if (s.state !== "working") s.since = s.state === "waiting" ? s.since : now; s.state = "working"; s.doing = deed(m.tool, m.target) }
    else if (m.ev === "PermissionRequest") { s.state = "waiting"; s.text = wish(m.tool) }
    else if (m.ev === "Attention") { s.state = "waiting"; s.text = String(m.text || "needs you").slice(0, 300) }
    else if (m.ev === "Stop") { s.state = "done"; s.text = String(m.text || "").slice(0, 600); s.doing = ""; s.took = now - s.since }
    else if (m.ev === "Notification") { if (s.state === "done" || !/waiting for your input/i.test(m.text || "")) return map; s.state = "idle" }
    else if (m.ev !== "SessionStart") return map
    out[m.sid] = s
    return out
}
/// The first line of something longer.
function first(text) { return (String(text || "").split("\n").filter(function (l) { return l.trim() })[0] || "").trim().slice(0, 240) }
/// The folder an agent works in, by its last name.
function folder(cwd, home) { var c = String(cwd || "").replace(/\/+$/, ""); return !c || c === home ? "~" : c.split("/").pop() }
/// The one thing worth saying about all of them, or null. `asks`: requests that can be answered here. `tone`: warn, good or "".
function gist(sessions, asks) {
    var waits = sessions.filter(function (s) { return s.state === "waiting" }), done = sessions.filter(function (s) { return s.state === "done" && !s.seen }), busy = sessions.filter(function (s) { return s.state === "working" })
    if (asks.length) return { title: asks[0].name + " " + (asks[0].questions.length ? "has a question" : wish(asks[0].tool)), more: asks.length - 1, tone: "warn" }
    if (waits.length) return { title: waits.length > 1 ? waits.length + " agents need you" : waits[0].name + " needs you", more: 0, tone: "warn" }
    if (done.length) return { title: done.length > 1 ? done.length + " agents are done" : done[0].name + " is done", more: 0, tone: "good" }
    if (busy.length) return { title: busy.length > 1 ? busy.length + " agents at work" : busy[0].name + " is at work", more: 0, tone: "" }
    return null
}

// ── The companion ──
/// An answer of its brain: the words, and the orders in it, `[[do night]]`. An order that is still arriving is not shown.
function orders(text) {
    var list = [], said = text.replace(/\[\[\s*([a-z]+)\s*([^\]\n]*)\]\]/g, function (_, what, rest) { list.push({ what: what, rest: rest.trim() }); return "" })
    return { text: said.replace(/\[\[[^\]]*\]?$/, "").replace(/\n{3,}/g, "\n\n").trim(), orders: list }
}
/// What the brain may set: options with a fixed set of values. Never words, because those can be commands, and never its own brain.
function tame(o) { return o.t === undefined && !/^mod\.companion\.(brain|model|effort|knows|does|web|agents)$/.test(o.k) }
/// The value `word` stands for in option `key`; undefined if it may not be that.
function setting(key, word) {
    var o = OPTIONS.filter(function (x) { return x.k === key && tame(x) })[0]
    if (!o) return undefined
    word = word.replace(/^["']|["']$/g, "")
    if (o.c) return /^#[0-9a-f]{6}$/i.test(word) ? word : undefined
    if (o.r) { var n = parseFloat(word); return isFinite(n) ? +Math.min(o.r[1], Math.max(o.r[0], Math.round(n / o.r[2]) * o.r[2])).toFixed(3) : undefined }
    if (o.many) return word.split(/[,\s]+/).filter(function (w) { return o.many.indexOf(w) >= 0 })
    if (o.o) { var hit = o.o.map(function (x) { return Array.isArray(x) ? x[0] : x }).filter(function (x) { return String(x) === word }); return hit.length ? hit[0] : undefined }
    return /^(on|true|yes)$/i.test(word) ? true : /^(off|false|no)$/i.test(word) ? false : undefined
}
/// The same options, as its brain reads them.
function guide() {
    return OPTIONS.filter(tame).map(function (o) { return o.k + " (" + o.l + "): " + (o.c ? "#rrggbb" : o.r ? o.r[0] + " to " + o.r[1] : o.many ? "some of " + o.many.join(",") : o.o ? o.o.map(function (x) { return Array.isArray(x) ? x[0] : x }).join("|") : "on|off") }).join("\n")
}

// ── Lines ──
/// `v` with `k` points between each two, on a curve that goes through all of them and never past their range.
function curve(v, k) {
    var out = []
    for (var i = 0; i < v.length - 1; i++) {
        var a = v[Math.max(0, i - 1)], b = v[i], c = v[i + 1], d = v[Math.min(v.length - 1, i + 2)], lo = Math.min(b, c), hi = Math.max(b, c)
        for (var j = 0; j < k; j++) {
            var t = j / k, y = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
            out.push(Math.min(hi, Math.max(lo, y)))
        }
    }
    out.push(v[v.length - 1])
    return out
}
/// The sky of a WMO code for the shader.
function heaven(code) {
    var r = (code >= 51 && code <= 57) ? 0.4 : (code >= 61 && code <= 67) || (code >= 80 && code <= 82) || code >= 95 ? 1 : 0
    var s = (code >= 71 && code <= 77) || code === 85 || code === 86 ? 1 : 0
    return { cloud: code === 0 ? 0.05 : code === 1 ? 0.25 : code === 2 ? 0.5 : code === 3 ? 0.85 : code <= 48 ? 0.6 : 0.95, rain: r, snow: s, fog: code === 45 || code === 48 ? 1 : 0, storm: code >= 95 ? 1 : 0 }
}
