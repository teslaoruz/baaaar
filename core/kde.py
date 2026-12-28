#!/usr/bin/env python3
"""Windows and desktops of KDE Plasma, one JSON object per line on stdout.

KWin tells other programs nothing about windows, but it runs scripts: one is loaded
here, and it reports over D-Bus. Orders come in on stdin: `activate <id>`, `close <id>`,
`desktop <id>`. Everything else the bar needs from KDE it gets like on any desktop.
"""
import os
import sys
import tempfile

from gi.repository import Gio, GLib

NAME = f"org.bar.Kde{os.getpid()}"
IFACE = "org.bar.Kde"
XML = f"<node><interface name='{IFACE}'><method name='State'><arg type='s' direction='in'/></method></interface></node>"
WATCH = """
function report() {
    callDBus("NAME", "/", "IFACE", "State", JSON.stringify({
        windows: workspace.windowList().filter(w => w.normalWindow && !w.skipTaskbar).map(w => ({
            id: String(w.internalId), app: w.desktopFileName || w.resourceClass, title: w.caption,
            on: w.active, urgent: w.demandsAttention, screens: w.output ? [w.output.name] : [] })),
        spaces: workspace.desktops.map((d, i) => ({ id: d.id, name: String(i + 1), on: d === workspace.currentDesktop,
            used: workspace.windowList().some(w => w.normalWindow && w.desktops.some(o => o.id === d.id)) }))
    }));
}
function watch(w) {
    for (const s of ["captionChanged", "activeChanged", "demandsAttentionChanged", "desktopsChanged", "outputChanged"]) if (w[s]) w[s].connect(report);
}
workspace.windowList().forEach(watch);
workspace.windowAdded.connect(w => { watch(w); report(); });
workspace.windowRemoved.connect(report);
workspace.windowActivated.connect(report);
workspace.currentDesktopChanged.connect(report);
workspace.desktopsChanged.connect(report);
report();
""".replace("NAME", NAME).replace("IFACE", IFACE)
DO = {
    "activate": "for (const w of workspace.windowList()) if (String(w.internalId) === 'ID') workspace.activeWindow = w;",
    "close": "for (const w of workspace.windowList()) if (String(w.internalId) === 'ID') w.closeWindow();",
    "desktop": "for (const d of workspace.desktops) if (d.id === 'ID') workspace.currentDesktop = d;",
}

bus = Gio.bus_get_sync(Gio.BusType.SESSION)


def kwin(path, iface, method, args=None):
    return bus.call_sync("org.kde.KWin", path, iface, method, args, None, 0, 5000, None)


def run(code, name):
    with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False) as f:
        f.write(code)
    try:
        n = kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript", GLib.Variant("(ss)", (f.name, name)))[0]
        kwin(f"/Scripting/Script{n}", "org.kde.kwin.Script", "run")
    finally:
        os.unlink(f.name)


def unload(name):
    kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (name,)))


def order(channel, _condition):
    line = channel.readline()
    if not line:
        loop.quit()
        return False
    what, _, target = line.strip().partition(" ")
    # Ids are UUIDs in braces or numbers; anything else does not go into a script.
    if what in DO and target.replace("-", "").strip("{}").isalnum():
        run(DO[what].replace("ID", target), NAME + "-do")
        unload(NAME + "-do")
    return True


def state(_bus, _sender, _path, _iface, _method, args, invocation):
    print(args[0], flush=True)
    invocation.return_value(None)


loop = GLib.MainLoop()
bus.register_object("/", Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], state, None, None)
Gio.bus_own_name_on_connection(bus, NAME, 0, None, None)
stdin = GLib.IOChannel.unix_new(sys.stdin.fileno())
GLib.io_add_watch(stdin, GLib.IO_IN | GLib.IO_HUP, order)
try:
    run(WATCH, NAME)
    loop.run()
finally:
    unload(NAME)
