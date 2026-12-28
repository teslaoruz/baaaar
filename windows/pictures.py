"""python windows/pictures.py <folder> [panel…] : starts the bar, opens each panel and photographs the whole screen."""
import subprocess
import sys
import time
from pathlib import Path

from PySide6.QtGui import QGuiApplication

HOST = [sys.executable, str(Path(__file__).resolve().parent / "host.py")]
out, panels = Path(sys.argv[1]), sys.argv[2:]
out.mkdir(parents=True, exist_ok=True)
app = QGuiApplication([])
log = (out / "log.txt").open("w+", encoding="utf-8")


def shoot(name):
    app.processEvents()
    if not QGuiApplication.primaryScreen().grabWindow(0).save(str(out / f"{name}.png")):
        print(f"no picture of {name}")


def tell(*words):
    r = subprocess.run([*HOST, *words], capture_output=True, text=True, timeout=30)
    print(*words, "->", r.stdout.strip() or r.stderr.strip() or "done")
    return r.returncode


bar = subprocess.Popen(HOST, stdout=log, stderr=subprocess.STDOUT)
for _ in range(40):                   # reading the Start menu can take a while the first time
    time.sleep(1)
    if bar.poll() is not None or tell("get", "look.theme") == 0:
        break
time.sleep(4)
shoot("bar")
failed = 0
for p in panels:
    failed += tell("toggle", p)
    time.sleep(3)
    shoot(p.replace(":", "-"))
    failed += tell("close")
    time.sleep(1)
failed += tell("quit")
try:
    bar.wait(10)
except subprocess.TimeoutExpired:
    print("the bar did not end")
    bar.kill()
    failed += 1
log.seek(0)
print("--- the bar said:\n" + log.read())
sys.exit(1 if failed or bar.returncode else 0)
