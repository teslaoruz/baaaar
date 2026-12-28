"""python windows/pictures.py <folder> [panel…] : starts the bar, opens each panel and photographs the whole screen.
BAAAAR_EXE: an installed bar to do that with."""
import ctypes
import ctypes.wintypes
import os
import subprocess
import sys
import time
from pathlib import Path

from PySide6.QtGui import QGuiApplication

os.environ["USERNAME"] = "Sam"       # a name for the pictures that belongs to nobody


def paper(to):
    """A quiet background of our own."""
    from PySide6.QtGui import QColor, QImage, QLinearGradient, QPainter
    image = QImage(1600, 900, QImage.Format.Format_RGB32)
    p, g = QPainter(image), QLinearGradient(0, 0, 1600, 900)
    for at, colour in ((0, "#8fb7c9"), (0.55, "#c9d8c5"), (1, "#f0d9a8")):
        g.setColorAt(at, QColor(colour))
    p.fillRect(image.rect(), g)
    p.end()
    return image.save(str(to))


def larger():
    mode = ctypes.create_string_buffer(220)          # DEVMODEW
    ctypes.memmove(ctypes.addressof(mode) + 68, (220).to_bytes(2, "little"), 2)
    ctypes.memmove(ctypes.addressof(mode) + 72, (0x180000).to_bytes(4, "little"), 4)
    ctypes.memmove(ctypes.addressof(mode) + 172, (1600).to_bytes(4, "little") + (900).to_bytes(4, "little"), 8)
    print("a larger screen:", ctypes.windll.user32.ChangeDisplaySettingsW(mode, 0) == 0)


HOST = [os.environ["BAAAAR_EXE"]] if "BAAAAR_EXE" in os.environ else [sys.executable, str(Path(__file__).resolve().parent / "host.py")]
out, panels = Path(sys.argv[1]), sys.argv[2:]
out.mkdir(parents=True, exist_ok=True)
if os.name == "nt":
    larger()
    paper(out / "paper.png")
    ctypes.windll.user32.SystemParametersInfoW(20, 0, str((out / "paper.png").resolve()), 3)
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


def mouse():
    """Moves the pointer along the bar: it has to take clicks on the islands and let them through between them. Then clicks the first one."""
    user = ctypes.windll.user32
    user.WindowFromPoint.argtypes, user.WindowFromPoint.restype = [ctypes.wintypes.POINT], ctypes.c_void_p
    user.GetForegroundWindow.restype = ctypes.c_void_p
    user.GetWindowThreadProcessId.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
    work, pid, seen = ctypes.wintypes.RECT(), ctypes.wintypes.DWORD(), ""
    user.SystemParametersInfoW(0x30, 0, ctypes.byref(work), 0)
    step, y = 12, work.bottom + 20
    for x in range(0, work.right, step):
        user.SetCursorPos(x, y)
        time.sleep(0.07)
        user.GetWindowThreadProcessId(user.WindowFromPoint(ctypes.wintypes.POINT(x, y)), ctypes.byref(pid))
        seen += "#" if pid.value == bar.pid else "."
    print("takes clicks:", seen)
    if "#" not in seen or "." not in seen.strip("."):
        print("the bar takes the wrong clicks")
        return 1
    user.SetCursorPos((seen.index("#") + 1) * step, y)
    time.sleep(0.3)
    pid.value = 0
    user.mouse_event(2, 0, 0, 0, 0)
    user.mouse_event(4, 0, 0, 0, 0)
    then = time.monotonic()
    while pid.value != bar.pid and time.monotonic() < then + 8:
        time.sleep(0.02)
        user.GetWindowThreadProcessId(user.GetForegroundWindow(), ctypes.byref(pid))
    took = time.monotonic() - then
    print(f"the first click opened the launcher after {took:.2f} s")
    time.sleep(1)
    shoot("clicked")
    tell("close")
    user.SetCursorPos(5, 5)
    return 1 if took > 1.5 else 0


bar = subprocess.Popen(HOST, stdout=log, stderr=subprocess.STDOUT)
for _ in range(40):                   # reading the Start menu can take a while the first time
    time.sleep(1)
    if bar.poll() is not None or tell("get", "look.theme") == 0:
        break
time.sleep(4)
shoot("bar")
failed = mouse() if os.name == "nt" else 0
for p in panels:
    failed += tell("toggle", p)
    time.sleep(3)
    shoot(p.replace(":", "-"))
    failed += tell("close")
    time.sleep(1)
failed += tell("set", "look.theme", '"dark"')
time.sleep(1)
shoot("bar-dark")
for p in panels[:2]:
    failed += tell("toggle", p)
    time.sleep(3)
    shoot(f"{p}-dark")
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
