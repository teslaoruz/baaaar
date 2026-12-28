pragma Singleton
// Colours. Everything is made from three: background, text and accent.
import QtQuick
import Quickshell
import Quickshell.Io
import "logic.js" as L

Singleton {
    id: root
    readonly property var k: Config.c.look
    readonly property bool dark: k.theme === "auto" ? Application.styleHints.colorScheme !== Qt.ColorScheme.Light : k.theme === "dark"
    readonly property var set: L.PALETTES[k.palette]?.[dark ? "dark" : "light"] ?? null
    readonly property bool custom: k.palette === "custom"
    property color found: "#8b7cff"   // from the wallpaper

    readonly property color accent: custom ? k.accent : set ? set[2] : dark ? Qt.hsla(Math.max(0, found.hslHue), Math.min(0.72, found.hslSaturation), Math.min(0.76, Math.max(0.66, found.hslLightness)), 1)
        : Qt.hsla(Math.max(0, found.hslHue), Math.min(0.7, found.hslSaturation), found.hslHue > 0.55 && found.hslHue < 0.85 ? 0.57 : 0.4, 1)   // blue looks darker than it is
    readonly property color back: dark && k.black ? "#000000" : custom ? k.background : set ? set[0] : Qt.hsla(Math.max(0, accent.hslHue), dark ? 0.24 : 0.3, dark ? 0.085 : 0.97, 1)
    readonly property color text: custom ? k.text : set ? set[1] : dark ? "#f6f6f8" : "#16161a"
    readonly property color good: set ? set[3] : dark ? "#63c08a" : "#1a7a44"
    readonly property color warn: set ? set[4] : dark ? "#e2ab52" : "#a55b00"
    readonly property color bad: set ? set[5] : dark ? "#ea6a64" : "#c92f2a"
    readonly property color dim: Qt.alpha(text, 0.66)
    readonly property color faint: Qt.alpha(text, 0.55)
    readonly property color card: Qt.alpha(text, 0.05)
    readonly property color track: Qt.alpha(text, 0.12)
    readonly property color glow: Qt.alpha(text, 0.08)
    readonly property color rim: k.fill === "outline" ? Qt.alpha(accent, 0.75) : Qt.alpha(text, dark ? 0.12 : 0.11)

    // Windows has no blur for windows like these, and words behind a panel would show through it.
    // Without a surface of their own islands are bare, but a panel always needs one to be readable.
    readonly property color island: Qt.alpha(back, k.fill === "glass" ? k.opacity : k.fill === "solid" ? 1 : k.fill === "outline" ? k.opacity : 0)
    readonly property color panel: Qt.alpha(back, k.fill === "solid" || Wm.desktop === "Windows" ? 1 : k.fill === "glass" ? Math.min(1, k.opacity + (dark ? 0.12 : 0.22)) : 0.94)
    readonly property bool blur: k.blur && k.fill !== "solid" && k.fill !== "none"
    readonly property bool plain: k.colour === "mono"
    readonly property bool quiet: plain || k.colour === "duo"      // icons in the colour of the text
    /// What is switched on or in front.
    readonly property color active: plain ? text : accent
    readonly property string font: k.font || Application.font.family

    /// The colour of a module: its own, or that of its family, turned from the accent so that they stay relatives.
    function ink(kind) { return Config.c.colors[kind] || (quiet ? text : k.colour === "family" ? family[L.FAMILY[kind]] ?? accent : accent) }
    /// The same where there is room for colour: sliders, gauges and graphs in the panels.
    function tone(kind) { return quiet && !Config.c.colors[kind] ? active : ink(kind) }
    function turn(by) { return accent.hslSaturation < 0.12 ? accent : Qt.hsla((accent.hslHue + by + 1) % 1, accent.hslSaturation, dark ? Math.max(0.64, accent.hslLightness) : Math.min(0.46, accent.hslLightness), 1) }
    readonly property var family: ({ machine: turn(0.42), link: turn(-0.12), sound: turn(0.16), good: good, warm: warn, bad: bad })
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    function v(c) { return Qt.vector4d(c.r, c.g, c.b, c.a) }   // shaders get colours already multiplied by their alpha, these not
    function shader(name) { return "file://" + Quickshell.shellPath("shaders/" + name + ".frag.qsb") }

    /// Black or white, whichever is easier to read on `c`.
    function on(c) { return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.55 ? "#111114" : "#ffffff" }
    function load(v, c) { return v > 0.92 ? bad : v > 0.8 ? warn : c }

    ColorQuantizer {
        id: colours
        depth: 4
        rescaleSize: 96
        onColorsChanged: {
            const a = L.accent(colors.map(c => ({ h: Math.max(0, c.hslHue), s: c.hslSaturation, l: c.hslLightness })))
            if (a) root.found = Qt.hsla(a.h, a.s, a.l, 1)
            else if (colors.length) root.found = "#a9acb8"   // a grey picture
        }
    }
    readonly property url picture: colours.source
    function look() { later.restart() }
    Timer { id: later; interval: 900; onTriggered: find.running = true }
    Process {
        id: find
        command: [Quickshell.shellPath("core/wallpaper.sh")]
        stdout: StdioCollector { onStreamFinished: root.use(text.trim()) }
    }
    function use(file) {
        const url = file ? "file://" + file.split("/").map(encodeURIComponent).join("/") : ""
        if (url && String(colours.source) !== url) colours.source = url
    }
    // Nobody announces a new wallpaper in a way that works everywhere, so look now and then.
    Timer {
        interval: 60000; repeat: true; triggeredOnStart: true
        running: true
        onTriggered: root.k.wallpaper ? root.use(root.k.wallpaper) : find.running = true
    }
}
