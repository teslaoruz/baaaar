"""python windows/test_host.py : what can be checked on any system. On Windows it also asks Windows itself."""
import ast
import os
import re
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from PySide6.QtGui import QGuiApplication

import host

tree = ast.parse((HERE / "win.py").read_text(encoding="utf-8"))

# Every script in the QML has an answer on Windows, apart from the user's own commands.
pieces = [k.value for k in next(n for n in tree.body if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "SCRIPTS").value.keys]
scripts = [(f, m[1]) for d in ("core", "modules", "panels", "ui") for f in (HERE.parent / d).glob("*.qml")
           for m in re.finditer(r'"sh", "-c", *(["\'`].*?)(?:\]|$)', f.read_text(encoding="utf-8"), re.S)]
assert len(scripts) > 8, "the search for scripts finds nothing"
for f, script in scripts:
    assert any(p in script for p in pieces), f"{f.name}: Windows has no answer to {script[:90]}"

# No function there has the name of something else.
made = [n.name for n in tree.body if isinstance(n, (ast.FunctionDef, ast.ClassDef))]
made += [t.id for n in tree.body if isinstance(n, ast.Assign) for t in n.targets if isinstance(t, ast.Name)]
assert len(made) == len(set(made)), {n for n in made if made.count(n) > 1}

# Both systems offer host.py the same functions.
used = set(re.findall(r"\bsystem\.([a-z_]+)\(", (HERE / "host.py").read_text(encoding="utf-8")))
for name in ("win.py", "linux.py"):
    there = {n.name for n in ast.parse((HERE / name).read_text(encoding="utf-8")).body if isinstance(n, ast.FunctionDef)}
    missing = used - there - ({"line"} if name == "linux.py" else set())        # only used behind native()
    assert not missing, f"{name} lacks {missing}"

# Which clicks are for the bar.
space = {}
exec(compile(ast.Module([n for n in tree.body if getattr(n, "name", "") == "hit"], []), "win.py", "exec"), space)
hit = space["hit"]
assert hit(None, 5, 5) and not hit([], 5, 5)
assert hit([(0, 0, 10, 10, False)], 9, 9) and not hit([(0, 0, 10, 10, False)], 10, 9)
assert not hit([(0, 0, 100, 100, False), (0, 90, 100, 10, True)], 50, 95)

# A list keeps what stays, and says exactly what changed.
if os.name != "nt":
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
app = QGuiApplication([])          # pictures need more than a QCoreApplication
for old, new in (("abcd", "dbxa"), ("", "ab"), ("ab", ""), ("abc", "cab"), ("aab", "aba"), ("abc", "abc")):
    model, seen = host.Values(values=old), list(old)
    model.rowsAboutToBeRemoved.connect(lambda p, a, b: seen.__delitem__(slice(a, b + 1)))
    model.rowsInserted.connect(lambda p, a, b: seen.__setitem__(slice(a, a), [model.data(model.index(i)) for i in range(a, b + 1)]))
    model.rowsMoved.connect(lambda p, a, b, q, to: seen.insert(to, seen.pop(a)))
    model._set(list(new))
    assert model._values == list(new) == seen, (old, new, model._values, seen)

if os.name == "nt":
    import win
    print("memory:", win.pretend("/proc/meminfo").split("\n")[0], "| net:", win.pretend("/proc/net/dev").strip())
    assert float(win.pretend("/proc/uptime")) > 0
    assert len(win.pretend("/proc/stat").split("\n")) == os.cpu_count() + 1
    top = win.busiest().split("\n")
    print("busiest:", top)
    assert len(top) == 6 and int(top[0].split(" ")[0]) > 1000
    assert "C:" in win.answer(["df", "-l"])
    found = win.apps()
    print(len(found), "apps:", ", ".join(a["name"] for a in found[:12]))
    then = time.monotonic()
    bare = [a["name"] for a in found if win.icon(a["icon"]).isNull()]
    print(f"icons read in {time.monotonic() - then:.1f} s, without one:", bare)
    assert len(found) > 20 and len(bare) < len(found) / 10
print("ok")
