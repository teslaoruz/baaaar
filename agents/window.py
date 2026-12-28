#!/usr/bin/env python3
"""The window an agent runs in, found through the parents of its process.

    window.py show PID [ID]   brings it to the front; ID is a window already known
    window.py seen PID...     prints those whose window is in front now
"""
import json
import os
import subprocess
import sys

NIRI = "niri" in os.environ.get("XDG_CURRENT_DESKTOP", "").lower()


def ask(*line):
    return json.loads(subprocess.run(line, capture_output=True, text=True, timeout=3).stdout)


def windows():
    """[(process, id, in front)]"""
    if NIRI:
        return [(w["pid"], str(w["id"]), w["is_focused"]) for w in ask("niri", "msg", "-j", "windows")]
    return [(w["pid"], w["address"], w.get("focusHistoryID") == 0) for w in ask("hyprctl", "-j", "clients")]


def parents(pid):
    while pid > 1:
        yield pid
        try:
            stat = open(f"/proc/{pid}/stat").read()
        except OSError:
            return
        pid = int(stat[stat.rindex(")") + 2:].split()[1])


def of(pid, all_):
    # shortcut: a terminal with one process for all its windows gives the first of them; pass the ID when it is known
    for p in parents(pid):
        hit = [w for w in all_ if w[0] == p]
        if hit:
            return hit
    return []


def show(window):
    if NIRI:
        return subprocess.run(["niri", "msg", "action", "focus-window", "--id", window]).returncode
    old = subprocess.run(["hyprctl", "dispatch", "focuswindow", f"address:{window}"], capture_output=True, text=True)
    if old.stdout.strip() != "ok":      # configs in Lua take another form
        subprocess.run(["hyprctl", "dispatch", f'hl.dsp.focus({{ window = "address:{window}" }})'], capture_output=True)
    return 0


if __name__ == "__main__":
    what, *rest = sys.argv[1:] or [""]
    if what == "show" and rest:
        there = windows()
        known = rest[1] if len(rest) > 1 and any(w[1] == rest[1] for w in there) else ""
        hit = of(int(rest[0] or 0), there)
        sys.exit(show(known or hit[0][1]) if known or hit else 1)
    elif what == "seen":
        there = windows()
        print(*[p for p in rest if p.isdigit() and any(w[2] for w in of(int(p), there))])
    else:
        sys.exit(__doc__)
