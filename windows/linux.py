"""What host.py asks the system, on Linux: only enough to work on the interface there. The bar for Linux is Quickshell's."""
import configparser
import os
import shlex
import subprocess
from pathlib import Path

from PySide6.QtCore import Property, QObject, Signal, Slot
from PySide6.QtGui import QIcon


def apps():
    seen = {}
    for base in (Path.home() / ".local/share/applications", Path("/usr/share/applications")):
        for f in sorted(base.glob("*.desktop")):
            c = configparser.RawConfigParser(strict=False, delimiters="=")
            c.optionxform = str
            try:
                c.read(f, encoding="utf-8")
                e = c["Desktop Entry"]
            except (configparser.Error, KeyError, UnicodeDecodeError, OSError):
                continue
            if f.stem not in seen and e.get("Type") == "Application":
                seen[f.stem] = {"id": f.stem, "name": e.get("Name", f.stem), "genericName": e.get("GenericName", ""), "comment": e.get("Comment", ""),
                                "icon": e.get("Icon", ""), "keywords": e.get("Keywords", "").split(";"), "categories": e.get("Categories", "").split(";"),
                                "noDisplay": e.get("NoDisplay") == "true", "run": e.get("Exec", ""), "also": [e.get("StartupWMClass", f.stem)]}
    return list(seen.values())


def launch(run):
    subprocess.Popen([a for a in shlex.split(run) if a[0] != "%"], start_new_session=True)


def icon(name):
    return QIcon(name) if name.startswith("/") else QIcon.fromTheme(name)


def idle_seconds():
    return 0


def answer(command):
    # A test must never change the desktop it runs on.
    return "" if Path(command[0]).name in ("busctl", "wallpaper.sh") else None


def pretend(path):
    return None


def asked(service, name, value):
    return True


def serve(made, app):
    pass


def native(command):
    return None


def home():
    return {}


def short(name):
    return name


def stranger(name):
    return None


def window_focus(window, wanted):
    if wanted:
        window.requestActivate()


def moved():
    return []


def leave():
    pass


def window_added(window):
    pass


def window_mask(window, places):
    assert places is None or all(len(p) == 5 for p in places), places      # what win.py relies on


def window_reserve(window, height, bottom):
    return 0


def stay_awake(on):
    pass


class Windows(QObject):
    changed = Signal()
    # BAAAAR_WINDOWS: apps that count as open, for pictures and tests.
    all = Property("QVariantList", lambda s: [{"of": i, "app": a, "title": a, "on": not i, "urgent": False, "screens": []}
                                              for i, a in enumerate(filter(None, os.environ.get("BAAAAR_WINDOWS", "").split(",")))], notify=changed)
    layouts = Property("QVariantList", lambda s: ["English"], notify=changed)
    layout = Property(int, lambda s: 0, notify=changed)

    @Slot("QVariant")
    def activate(self, which):
        pass

    @Slot("QVariant")
    def close(self, which):
        pass

    @Slot()
    def nextLayout(self):
        pass

    @Slot(str)
    def session(self, what):
        print("session:", what)
