"""What host.py asks Windows. Only Windows' own libraries, through ctypes. linux.py has the same names."""
import ctypes
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import urllib.request
import winreg
from ctypes import POINTER, WINFUNCTYPE, Structure, byref, c_byte, c_float, c_int, c_long, c_longlong, c_size_t, c_ulong, c_ulonglong, c_ushort, c_void_p, c_wchar, c_wchar_p, sizeof, wintypes
from pathlib import Path
from uuid import UUID

from PySide6.QtCore import Property, QFileInfo, QMimeData, QObject, Qt, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QGuiApplication, QIcon, QImage, QPixmap

user, kernel, shell, gdi, dwm = (ctypes.WinDLL(n, use_last_error=True) for n in ("user32", "kernel32", "shell32", "gdi32", "dwmapi"))
iphlp, powrprof, ntdll, ole = (ctypes.WinDLL(n) for n in ("iphlpapi", "powrprof", "ntdll", "ole32"))
HWND, DWORD, BOOL, RECT, POINT, LPWSTR = wintypes.HWND, wintypes.DWORD, wintypes.BOOL, wintypes.RECT, wintypes.POINT, wintypes.LPWSTR


def says(dll, name, result, *args):
    f = getattr(dll, name)
    f.restype, f.argtypes = result, args
    return f


GetWindowLong = says(user, "GetWindowLongPtrW", c_longlong, HWND, c_int)
SetWindowLong = says(user, "SetWindowLongPtrW", c_longlong, HWND, c_int, c_longlong)
SetWindowPos = says(user, "SetWindowPos", BOOL, HWND, HWND, c_int, c_int, c_int, c_int, wintypes.UINT)
PostMessage = says(user, "PostMessageW", BOOL, HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM)
GetForegroundWindow = says(user, "GetForegroundWindow", HWND)
OpenProcess = says(kernel, "OpenProcess", wintypes.HANDLE, DWORD, BOOL, DWORD)
CloseHandle = says(kernel, "CloseHandle", BOOL, wintypes.HANDLE)
for f in ("IsWindowVisible", "IsIconic", "SetForegroundWindow", "GetWindowTextLengthW"):
    getattr(user, f).argtypes = [HWND]
user.GetWindowTextW.argtypes = [HWND, LPWSTR, c_int]
user.GetWindowThreadProcessId.argtypes = [HWND, POINTER(DWORD)]
user.GetWindowRect.argtypes = [HWND, POINTER(RECT)]
user.GetClassNameW.argtypes = [HWND, LPWSTR, c_int]
user.ShowWindow.argtypes = [HWND, c_int]
user.SetLayeredWindowAttributes.argtypes = [HWND, DWORD, c_byte, DWORD]
says(user, "GetWindow", HWND, HWND, wintypes.UINT)
says(user, "MonitorFromWindow", wintypes.HMONITOR, HWND, DWORD)
says(user, "GetMonitorInfoW", BOOL, wintypes.HMONITOR, c_void_p)
says(user, "GetKeyboardLayout", c_void_p, DWORD)
user.GetKeyboardLayoutList.argtypes = [c_int, c_void_p]
dwm.DwmGetWindowAttribute.argtypes = [HWND, DWORD, c_void_p, DWORD]
says(shell, "ShellExecuteW", c_void_p, HWND, c_wchar_p, c_wchar_p, c_wchar_p, c_wchar_p, c_int)

TRANSPARENT, LAYERED, TOOL, NOACTIVATE = 0x20, 0x80000, 0x80, 0x08000000
EXSTYLE = -20
gdi.GetObjectW.argtypes = [c_void_p, c_int, c_void_p]
gdi.DeleteObject.argtypes = [c_void_p]


# ================================================================ COM, for the sound and the icons

class GUID(Structure):
    _fields_ = [("b", c_byte * 16)]

    def __init__(self, text):
        super().__init__((c_byte * 16).from_buffer_copy(UUID(text).bytes_le))


class Com:
    """A COM object: ask(3, (c_int, …), …) calls the fourth function of its table and raises OSError if that fails."""

    def __init__(self, at):
        self.at = at

    def ask(self, index, types, *args):
        table = ctypes.cast(self.at, POINTER(POINTER(c_void_p))).contents
        return WINFUNCTYPE(ctypes.HRESULT, c_void_p, *types)(table[index])(self.at, *args)

    def get(self, index, types, *args):
        """The same for functions whose last argument is where they put another object."""
        out = c_void_p()
        self.ask(index, (*types, POINTER(c_void_p)), *args, byref(out))
        return Com(out)

    def __del__(self):
        if self.at:
            table = ctypes.cast(self.at, POINTER(POINTER(c_void_p))).contents
            WINFUNCTYPE(c_ulong, c_void_p)(table[2])(self.at)


# ================================================================ apps

def quiet(command, timeout=20):
    """What a console program prints, without its window."""
    r = subprocess.run(command, capture_output=True, stdin=subprocess.DEVNULL, timeout=timeout, creationflags=subprocess.CREATE_NO_WINDOW)
    return r.stdout.decode("utf-8", "replace")


def apps():
    # shortcut: read once, so an app that is installed later shows after a restart of the bar; watch the Start menu if that annoys.
    try:
        said = quiet(["powershell", "-NoProfile", "-NonInteractive", "-Command", "[Console]::OutputEncoding = [Text.Encoding]::UTF8; ConvertTo-Json -Compress @(Get-StartApps)"])
        found = json.loads(said)
    except (OSError, ValueError, subprocess.TimeoutExpired) as e:
        print(f"cannot read the Start menu: {e}", file=sys.stderr)
        return []
    targets = {}
    for base in (os.environ.get("ProgramData"), os.environ.get("APPDATA")):
        for f in Path(base or ".", "Microsoft/Windows/Start Menu/Programs").rglob("*.lnk"):
            targets.setdefault(f.stem.lower(), QFileInfo(str(f)).symLinkTarget().replace("/", "\\"))
    made = []
    for a in found:
        name, ident = a["Name"], a["AppID"]
        target = targets.get(name.lower(), "")
        also = [Path(p).stem for p in (target, ident) if p.lower().endswith(".exe")]
        if re.match(r"https?:|.*\.(url|chm|html?|txt|pdf)$", ident, re.I) or re.match(r"(uninstall|readme)\b", name, re.I):
            continue
        made.append({"id": ident, "name": name, "icon": "shell:AppsFolder\\" + ident, "run": "shell:AppsFolder\\" + ident, "also": [target, *also]})
    return made


def short(name):
    """What an app that was found by its program may also be known by."""
    return Path(name).stem if "\\" in name else name


def stranger(name):
    """An entry for a program that is not in the Start menu."""
    return {"id": name, "name": short(name), "icon": name, "run": name, "noDisplay": True} if "\\" in name else None


def launch(run):
    shell.ShellExecuteW(None, None, run, None, None, 1)


class BITMAP(Structure):
    _fields_ = [("kind", c_long), ("width", c_long), ("height", c_long), ("line", c_long), ("planes", c_ushort), ("depth", c_ushort), ("bits", c_void_p)]


class BITMAPINFO(Structure):
    _fields_ = [("size", DWORD), ("width", c_long), ("height", c_long), ("planes", c_ushort), ("depth", c_ushort), ("rest", DWORD * 6), ("colours", DWORD * 3)]


pictures = {}


def icon(name):
    """The picture the shell shows for an app or a file."""
    return QIcon(QPixmap.fromImage(picture(name)))


def warm(names):
    """Reads icons ahead, in a thread: a hundred of them take seconds, and the launcher would stand still for that when it opens."""
    ctypes.oledll.ole32.CoInitializeEx(None, 2)
    for name in names:
        picture(name)


def picture(name):
    if name not in pictures:
        found = QImage()
        try:
            item = c_void_p()
            f = says(shell, "SHCreateItemFromParsingName", ctypes.HRESULT, c_wchar_p, c_void_p, c_void_p, POINTER(c_void_p))
            f(name, None, byref(GUID("bcc18b79-ba16-442f-80c4-8a59c30c463b")), byref(item))
            bitmap = Com(item).get(3, (wintypes.SIZE, c_int), wintypes.SIZE(96, 96), 0x4)       # the icon, never a preview
            handle, bitmap.at = bitmap.at, None         # it is a bitmap, which is freed in another way
            found = image(handle)
            gdi.DeleteObject(handle)
        except OSError:
            pass
        pictures[name] = found        # only now: the other thread may look at any moment
    return pictures[name]


def image(handle):
    about = BITMAP()
    gdi.GetObjectW(handle, sizeof(about), byref(about))
    head = BITMAPINFO(size=40, width=about.width, height=-about.height, planes=1, depth=32)
    data = ctypes.create_string_buffer(about.width * about.height * 4)
    dc = says(user, "GetDC", wintypes.HDC, HWND)(None)
    says(gdi, "GetDIBits", c_int, wintypes.HDC, c_void_p, wintypes.UINT, wintypes.UINT, c_void_p, c_void_p, wintypes.UINT)(dc, handle, 0, about.height, data, byref(head), 0)
    says(user, "ReleaseDC", c_int, HWND, wintypes.HDC)(None, dc)
    return QImage(data.raw, about.width, about.height, about.width * 4, QImage.Format.Format_ARGB32_Premultiplied).copy()


# ================================================================ the bar's own windows

ours = {}            # window -> [places that take clicks or None, takes clicks now]
bars = {}            # window -> [height, at the bottom, inset]


class APPBAR(Structure):
    _fields_ = [("size", DWORD), ("hwnd", HWND), ("message", wintypes.UINT), ("edge", wintypes.UINT), ("rect", RECT), ("param", wintypes.LPARAM)]


says(shell, "SHAppBarMessage", c_size_t, DWORD, POINTER(APPBAR))


def style(window, on, off=0):
    hwnd = int(window.winId())
    now = GetWindowLong(hwnd, EXSTYLE)
    if now != (now | on) & ~off:
        SetWindowLong(hwnd, EXSTYLE, (now | on) & ~off)


def window_added(window):
    # Clicks go through a layered window that is transparent; clicks() takes that away where there is something to click.
    style(window, LAYERED | TRANSPARENT | TOOL | NOACTIVATE)
    user.SetLayeredWindowAttributes(int(window.winId()), 0, -1, 2)
    ours[window] = [[], False]
    window.destroyed.connect(lambda: (ours.pop(window, None), bars.pop(window, None)))


def window_mask(window, places):
    if window in ours:
        ours[window][0] = None if places is None else [tuple(p) for p in places]


def window_focus(window, wanted):
    if window not in ours:
        return
    if wanted:
        style(window, 0, NOACTIVATE)
        front(int(window.winId()))
    else:
        style(window, NOACTIVATE)


def hit(places, x, y):
    """Whether a click at x, y is for the bar: in one of the places, and in none that is taken away."""
    if places is None:
        return True
    within = [minus for px, py, w, h, minus in places if px <= x < px + w and py <= y < py + h]
    return bool(within) and not any(within)


def clicks():
    if user.GetAsyncKeyState(1) & 0x8000:      # something is being dragged
        return
    at = POINT()
    user.GetCursorPos(byref(at))
    for window, state in ours.items():
        r = RECT()
        user.GetWindowRect(int(window.winId()), byref(r))
        scale = window.devicePixelRatio()
        take = window.isVisible() and hit(state[0], (at.x - r.left) / scale, (at.y - r.top) / scale)
        if take != state[1]:
            state[1] = take
            style(window, 0 if take else TRANSPARENT, TRANSPARENT if take else 0)


def place(window, height, bottom, new=False):
    """Keeps a strip of the screen free, like the taskbar does. Returns how far from the edge it is, because of the taskbar."""
    bar = APPBAR(size=sizeof(APPBAR), hwnd=int(window.winId()), message=0x8001, edge=3 if bottom else 1)
    if not height:
        shell.SHAppBarMessage(1, byref(bar))
        return 0
    if new:
        shell.SHAppBarMessage(0, byref(bar))
    screen = window.screen()
    scale, g = screen.devicePixelRatio(), screen.geometry()
    left, top, w, h = g.x(), g.y(), round(g.width() * scale), round(g.height() * scale)       # Qt leaves the corner as Windows has it
    deep = round(height * scale)
    bar.rect = RECT(left, top + h - deep, left + w, top + h) if bottom else RECT(left, top, left + w, top + deep)
    shell.SHAppBarMessage(2, byref(bar))
    if bottom:
        bar.rect.top = bar.rect.bottom - deep
        inset = top + h - bar.rect.bottom
    else:
        bar.rect.bottom = bar.rect.top + deep
        inset = bar.rect.top - top
    shell.SHAppBarMessage(3, byref(bar))
    return inset / scale


def window_reserve(window, height, bottom):
    known = window in bars
    if not height and not known:
        return None
    inset = place(window, height, bottom, new=not known)
    if height:
        bars[window] = [height, bottom, inset]
    else:
        del bars[window]
    return inset


def moved():
    """[(window, inset)] of the bars that the taskbar has pushed elsewhere since the last look."""
    out = []
    for window, b in bars.items():
        inset = place(window, b[0], b[1])
        if inset != b[2]:
            b[2] = inset
            out.append((window, inset))
    return out


def leave():
    for window in list(bars):
        window_reserve(window, 0, False)


def stay_awake(on):
    kernel.SetThreadExecutionState(c_ulong(0x80000000 | (0x3 if on else 0)))


class LASTINPUT(Structure):
    _fields_ = [("size", wintypes.UINT), ("time", DWORD)]


def idle_seconds():
    last = LASTINPUT(size=sizeof(LASTINPUT))
    user.GetLastInputInfo(byref(last))
    return ((kernel.GetTickCount() - last.time) & 0xffffffff) / 1000


# ================================================================ the windows of others

class MONITOR(Structure):
    _fields_ = [("size", DWORD), ("all", RECT), ("work", RECT), ("flags", DWORD)]


def monitor(hwnd):
    m = MONITOR(size=sizeof(MONITOR))
    user.GetMonitorInfoW(user.MonitorFromWindow(hwnd, 2), byref(m))
    return m.all


def words(call, hwnd, size=512):
    text = ctypes.create_unicode_buffer(size)
    call(hwnd, text, size)
    return text.value


def program(pid):
    """The app a process belongs to: its id if it came from the Store, else the path of its program."""
    process = OpenProcess(0x1000, False, pid)
    if not process:
        return ""
    try:
        text, n = ctypes.create_unicode_buffer(1024), DWORD(1024)
        if says(kernel, "GetApplicationUserModelId", c_long, wintypes.HANDLE, POINTER(DWORD), LPWSTR)(process, byref(n), text) == 0:
            return text.value
        n = DWORD(1024)
        says(kernel, "QueryFullProcessImageNameW", BOOL, wintypes.HANDLE, DWORD, LPWSTR, POINTER(DWORD))(process, 0, text, byref(n))
        return text.value
    finally:
        CloseHandle(process)


def pid_of(hwnd):
    pid = DWORD()
    user.GetWindowThreadProcessId(hwnd, byref(pid))
    return pid.value


def each(call, *before):
    """The windows that EnumWindows or EnumChildWindows goes through."""
    found = []
    call(*before, WINFUNCTYPE(BOOL, HWND, wintypes.LPARAM)(lambda h, _: found.append(h) or True), 0)
    return found


def shown(hwnd):
    """Whether Alt+Tab would show it."""
    if not user.IsWindowVisible(hwnd) or not user.GetWindowTextLengthW(hwnd):
        return False
    looks = GetWindowLong(hwnd, EXSTYLE)
    if looks & TOOL or (user.GetWindow(hwnd, 4) and not looks & 0x40000):      # one that belongs to another, unless it asks for a button
        return False
    hidden = DWORD()
    dwm.DwmGetWindowAttribute(hwnd, 14, byref(hidden), 4)       # on another desktop, or an app that Windows has put to sleep
    return not hidden.value


class Windows(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._all, self._layouts, self._layout, self._ids, self._full = [], [], 0, {}, set()
        self._later = QTimer(self, interval=60, singleShot=True, timeout=self.look)
        self._often = QTimer(self, interval=2000, timeout=self.look)         # what no event tells: a new title in the background, the keyboard
        self._often.start()
        self._hear = WINFUNCTYPE(None, wintypes.HANDLE, DWORD, HWND, c_long, c_long, DWORD, DWORD)(self._event)
        for first, last in ((0x3, 0x3), (0x16, 0x17), (0x8001, 0x8003), (0x800C, 0x800C)):       # in front, minimised, made and gone, renamed
            says(user, "SetWinEventHook", wintypes.HANDLE, DWORD, DWORD, wintypes.HMODULE, c_void_p, DWORD, DWORD, DWORD)(first, last, None, ctypes.cast(self._hear, c_void_p), 0, 0, 2)
        self.look()

    def _event(self, hook, what, hwnd, thing, child, thread, when):
        if thing == 0 and hwnd and not self._later.isActive():
            self._later.start()

    def app(self, hwnd):
        pid = pid_of(hwnd)
        if (hwnd, pid) not in self._ids:
            app = program(pid)
            if app.lower().endswith("\\applicationframehost.exe"):       # the frame of a Store app; the app itself is inside
                app = next((program(p) for p in map(pid_of, each(user.EnumChildWindows, HWND(hwnd))) if p != pid), app)
            self._ids[hwnd, pid] = app
        return self._ids[hwnd, pid]

    def look(self):
        front_, mine = GetForegroundWindow(), os.getpid()
        screens = {(s.geometry().x(), s.geometry().y()): s.name() for s in QGuiApplication.screens()}
        seen = []
        for hwnd in each(user.EnumWindows):
            if shown(hwnd) and pid_of(hwnd) != mine:
                m = monitor(hwnd)
                name = screens.get((m.left, m.top))
                seen.append({"of": hwnd, "app": self.app(hwnd), "title": words(user.GetWindowTextW, hwnd), "on": hwnd == front_, "urgent": False, "screens": [name] if name else []})
        seen.sort(key=lambda w: w["of"])            # EnumWindows has the front one first, which would make the buttons jump
        self._ids = {k: v for k, v in self._ids.items() if any(w["of"] == k[0] for w in seen)}
        self._fullscreen(front_)

        n = user.GetKeyboardLayoutList(0, None)
        some = (c_void_p * max(n, 1))()
        user.GetKeyboardLayoutList(n, some)
        known = [(h or 0) & 0xffffffff for h in some]
        now = (user.GetKeyboardLayout(user.GetWindowThreadProcessId(front_, None)) or 0) & 0xffffffff
        layouts, layout = [language(h & 0xffff) for h in known], known.index(now) if now in known else self._layout
        if (seen, layouts, layout) != (self._all, self._layouts, self._layout):
            self._all, self._layouts, self._layout = seen, layouts, layout
            self.changed.emit()

    def _fullscreen(self, hwnd):
        """A film or a game gets the whole screen: the bars on it go behind."""
        full = None
        if hwnd and pid_of(hwnd) != os.getpid() and words(user.GetClassNameW, hwnd) not in ("Progman", "WorkerW", "Shell_TrayWnd"):
            r, m = RECT(), monitor(hwnd)
            user.GetWindowRect(hwnd, byref(r))
            if (r.left, r.top, r.right, r.bottom) == (m.left, m.top, m.right, m.bottom):
                full = (m.left, m.top)
        for window in ours:
            g = window.screen().geometry()
            behind = full == (g.x(), g.y())
            if behind != (window in self._full):
                (self._full.add if behind else self._full.discard)(window)
                SetWindowPos(int(window.winId()), 1 if behind else -1, 0, 0, 0, 0, 0x13)       # last or always in front; not moved, not activated

    all = Property("QVariantList", lambda s: s._all, notify=changed)
    layouts = Property("QVariantList", lambda s: s._layouts, notify=changed)
    layout = Property(int, lambda s: s._layout, notify=changed)

    @Slot("QVariant")
    def activate(self, hwnd):
        front(int(hwnd))

    @Slot("QVariant")
    def close(self, hwnd):
        PostMessage(int(hwnd), 0x10, 0, 0)

    @Slot()
    def nextLayout(self):
        PostMessage(GetForegroundWindow(), 0x50, 2, 0)
        self._later.start()

    @Slot(str)
    def line(self, command):
        line(command)

    @Slot(str)
    def session(self, what):
        if what == "lock":
            user.LockWorkStation()
        elif what in ("sleep", "hibernate"):
            powrprof.SetSuspendState(what == "hibernate", False, False)
        else:
            quiet(["shutdown", *{"logout": ["/l"], "restart": ["/r", "/t", "0"], "off": ["/s", "/t", "0"]}[what]])


def language(number):
    text = ctypes.create_unicode_buffer(80)
    kernel.GetLocaleInfoW(number, 0x1001, text, 80)         # the language, in English
    return text.value


def front(hwnd):
    if user.IsIconic(hwnd):
        user.ShowWindow(hwnd, 9)
    if not user.SetForegroundWindow(hwnd):
        # Windows only lets the program in front pass that on, or one that has just had a key press.
        user.keybd_event(0x12, 0, 0, 0)
        user.SetForegroundWindow(hwnd)
        user.keybd_event(0x12, 0, 2, 0)


# ================================================================ the numbers, in the form Linux has them in /proc

class MEMORY(Structure):
    _fields_ = [("size", DWORD), ("load", DWORD), ("total", c_ulonglong), ("free", c_ulonglong), ("rest", c_ulonglong * 5)]


class IFROW(Structure):
    _fields_ = [("name", c_wchar * 256), ("index", DWORD), ("type", DWORD), ("mtu", DWORD), ("speed", DWORD), ("n", DWORD), ("address", c_byte * 8), ("admin", DWORD), ("state", DWORD),
                ("changed", DWORD), ("received", DWORD), ("in_rest", DWORD * 5), ("sent", DWORD), ("out_rest", DWORD * 5), ("length", DWORD), ("description", c_byte * 256)]


def online():
    """The adapter that the way to the internet goes through."""
    index = DWORD()
    if iphlp.GetBestInterface(0x08080808, byref(index)):
        return None
    row = IFROW(index=index.value)
    return None if iphlp.GetIfEntry(byref(row)) else row


def pretend(path):
    if not path.startswith(("/proc/", "/sys/")):
        return None
    if path == "/proc/stat":
        n = os.cpu_count()
        raw = (c_longlong * (6 * n))()          # idle, kernel with idle, user, dpc, interrupt, count
        ntdll.NtQuerySystemInformation(8, raw, sizeof(raw), None)
        cores = [(raw[i * 6 + 2], raw[i * 6 + 1] - raw[i * 6], raw[i * 6]) for i in range(n)]
        line = lambda name, c: f"{name} {c[0]} 0 {c[1]} {c[2]} 0 0 0 0"
        return "\n".join([line("cpu", [sum(c[k] for c in cores) for k in range(3)])] + [line(f"cpu{i}", c) for i, c in enumerate(cores)])
    if path == "/proc/meminfo":
        m = MEMORY(size=sizeof(MEMORY))
        kernel.GlobalMemoryStatusEx(byref(m))
        return f"MemTotal: {m.total // 1024} kB\nMemAvailable: {m.free // 1024} kB\n"
    if path == "/proc/net/dev":
        row = online()
        return f"net: {row.received} 0 0 0 0 0 0 0 {row.sent}\n" if row else ""
    if path == "/proc/uptime":
        return str(says(kernel, "GetTickCount64", c_ulonglong)() / 1000)
    if path.startswith("/sys/class/backlight/"):
        return str(brightness() or 0)
    return ""


def brightness(to=None):
    """Of a laptop's own screen, 0 to 100; None without one."""
    lcd = says(kernel, "CreateFileW", c_void_p, c_wchar_p, DWORD, DWORD, c_void_p, DWORD, DWORD, c_void_p)("\\\\.\\LCD", 0, 3, None, 3, 0, None)
    if lcd in (None, c_void_p(-1).value):
        return None
    try:
        data, n = (c_byte * 3)(3, to or 0, to or 0), DWORD()
        done = says(kernel, "DeviceIoControl", BOOL, c_void_p, DWORD, c_void_p, DWORD, c_void_p, DWORD, POINTER(DWORD), c_void_p)
        if to is not None:
            return done(lcd, 0x23049C, data, 3, None, 0, byref(n), None)
        return data[1 if data[0] == 1 else 2] if done(lcd, 0x230498, None, 0, data, 3, byref(n), None) else None
    finally:
        CloseHandle(lcd)


ran = {}


def busiest():
    """The five programs that use most memory: KiB, percent of one core since the last time, name; and the number of cores."""
    global ran
    size = c_ulong(1 << 20)
    while True:
        raw = ctypes.create_string_buffer(size.value)
        if ntdll.NtQuerySystemInformation(5, raw, size, byref(size)) & 0xffffffff != 0xC0000004:       # too small
            break
        size.value += 1 << 16
    base, at, found, now = ctypes.addressof(raw), 0, {}, {}
    clock = says(kernel, "GetTickCount64", c_ulonglong)()
    while True:
        # Where things are in SYSTEM_PROCESS_INFORMATION of 64-bit Windows.
        number = lambda offset, kind=c_ulonglong: kind.from_address(base + at + offset).value
        pid, length, name = number(80), number(56, c_ushort), number(64)
        if pid and name:
            name, used = ctypes.wstring_at(name, length // 2).removesuffix(".exe").replace(" ", "\u00a0"), number(40) + number(48)
            now[pid] = used
            entry = found.setdefault(name, [0, 0])
            entry[0] += number(144) // 1024
            entry[1] += used - ran.get(pid, used)
        step = number(0, c_ulong)
        if not step:
            break
        at += step
    past = max(1, clock - ran.get("at", clock - 1000))
    ran = {**now, "at": clock}
    top = sorted(found.items(), key=lambda f: -f[1][0])[:5]
    return "\n".join([f"{mem} {cpu / past / 100:.1f} {name}" for name, (mem, cpu) in top] + [str(os.cpu_count())])       # times are in 100 ns


# ================================================================ what scripts do on Linux

def slashed(path):
    return "/" + str(path).replace("\\", "/")


def plain(path):
    return path[1:] if re.match(r"/[A-Za-z]:", path) else path


def disks():
    kinds = says(kernel, "GetDriveTypeW", wintypes.UINT, c_wchar_p)
    for n in range(26):
        root = f"{chr(65 + n)}:\\"
        if kernel.GetLogicalDrives() >> n & 1 and kinds(root) == 3:         # fixed ones
            try:
                yield root, shutil.disk_usage(root)
            except OSError:           # locked by BitLocker
                pass


def wallpaper(to=None):
    if to:
        user.SystemParametersInfoW(0x14, 0, c_wchar_p(plain(to).replace("/", "\\")), 3)
        return ""
    text = ctypes.create_unicode_buffer(520)
    user.SystemParametersInfoW(0x73, 520, text, 0)
    return slashed(text.value) if text.value else ""


def pictures(where):
    top = Path(plain(where))
    if not top.is_dir():
        return ""
    kinds = {".jpg", ".jpeg", ".png", ".webp"}
    return "\n".join(slashed(f) for f in top.rglob("*") if f.suffix.lower() in kinds and len(f.relative_to(top).parts) <= 4 and f.stat().st_size > 20480)


def home():
    """What the QML looks for in the environment."""
    return {"HOME": slashed(Path.home()), "USER": os.environ.get("USERNAME", ""), "XDG_RUNTIME_DIR": slashed(Path(os.environ["LOCALAPPDATA"], "Temp")),
            "BAAAAR_HOME": slashed(os.environ.get("BAAAAR_HOME") or Path(os.environ["APPDATA"], "baaaar")), "XDG_CURRENT_DESKTOP": "Windows",
            "EMBA_SOCKET": os.environ.get("EMBA_SOCKET") or "\\\\.\\pipe\\emba-" + os.environ.get("USERNAME", "user")}


def free(folder, name):
    """A name in the folder that is not taken yet."""
    f, i = folder / name, 2
    while f.exists():
        f, i = folder / f"{Path(name).stem} {i}{Path(name).suffix}", i + 1
    return f


def shelf(what, *args):
    if what == "look":
        def one(p):
            p = Path(plain(p))
            return "0\tdir\tinode/directory" if p.is_dir() else f"{p.stat().st_size}\tfile\t{mimetypes.guess_type(p.name)[0] or ''}" if p.exists() else "0\tgone\t"
        return "\n".join(map(one, args)) + "\n"
    if what == "copy":
        data = QMimeData()
        data.setUrls([QUrl(u) for u in args])
        QGuiApplication.clipboard().setMimeData(data)
        return ""
    folder = Path(plain(args[0]))
    folder.mkdir(parents=True, exist_ok=True)
    try:
        if what == "keep":
            out = []
            for p in map(Path, map(plain, args[1:])):
                to = free(folder, p.name)
                shutil.copytree(p, to) if p.is_dir() else shutil.copy2(p, to)
                out.append(slashed(to))
            return "\n".join(out)
        if what == "fetch":
            to = free(folder, re.sub(r'[<>:"|?*\\]', "_", args[1].split("?")[0].split("#")[0].split("/")[-1]) or "file")
            with urllib.request.urlopen(args[1], timeout=20) as r:         # shortcut: the bar waits meanwhile; use a thread if people drop big pictures
                data = r.read(100_000_001)
            if len(data) > 100_000_000:
                return ""
            to.write_bytes(data)
            return slashed(to)
    except (OSError, ValueError) as e:
        print(f"shelf: {e}", file=sys.stderr)
        return ""
    clip = QGuiApplication.clipboard()
    if clip.mimeData().hasUrls():
        return "\n".join("file " + u.toString() for u in clip.mimeData().urls() if u.isLocalFile())
    if clip.mimeData().hasText():
        return "words"
    if not clip.image().isNull():
        to = free(folder, "Picture.png")
        clip.image().save(str(to))
        return "file " + slashed(to)
    return ""


def scheme(dark):
    """Light or dark, for all programs."""
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", 0, winreg.KEY_SET_VALUE) as k:
        for name in ("AppsUseLightTheme", "SystemUsesLightTheme"):
            winreg.SetValueEx(k, name, 0, winreg.REG_DWORD, int(not dark))
    user.SendMessageTimeoutW(HWND(0xffff), 0x1A, 0, c_wchar_p("ImmersiveColorSet"), 2, 500, None)


def full_name():
    text, n = ctypes.create_unicode_buffer(256), c_ulong(256)
    return text.value if ctypes.WinDLL("secur32").GetUserNameExW(3, text, byref(n)) else ""


def remove(files):
    for f in files:
        Path(plain(f)).unlink(missing_ok=True)


# The scripts in the QML, by a piece of them that no other has. test_host.py looks that every one is here.
SCRIPTS = {
    "/proc/$p": lambda a: "\n".join(p for p in a if not program(int(p))),          # agents whose terminal is gone
    "FileManager1": lambda a: subprocess.Popen(["explorer", "/select,", plain(QUrl(a[0]).toLocalFile()).replace("/", "\\")]) and "",
    "gpu_busy_percent": lambda a: "",                                              # shortcut: no graphics load or temperature, Windows tells them only to drivers' own tools
    "/sys/class/backlight": lambda a: "lcd 100" if brightness() is not None else "",
    "getent passwd": lambda a: full_name(),
    "command -v $t": lambda a: "",                                                 # none of those programs; what needs them stays hidden
    "wl-copy": lambda a: "",
    "Recording %Y": lambda a: "",
    "pick-color": lambda a: "",
    "capslock numlock": lambda a: f"{user.GetKeyState(0x14) & 1}\n{user.GetKeyState(0x90) & 1}\n",
    "top -b": lambda a: busiest(),
}


def answer(command):
    """What a command of the bar would print on Linux, or None if it is a real one that has to be run."""
    name, args = command[0].replace("\\", "/").split("/")[-1], command[1:]
    if name == "sh" and args[:1] == ["-c"]:
        known = next((f for piece, f in SCRIPTS.items() if piece in args[1]), None)
        return known(args[3:]) if known else None
    if name == "df":
        if "--output=size,avail" in args:
            u = shutil.disk_usage(plain(args[-1]) if args[-1] != "/" else os.environ.get("SystemDrive", "C:") + "\\")
            return f"size avail\n{u.total} {u.free}"
        return "source size avail target\n" + "\n".join(f"{at} {u.total} {u.free} {at[:2]}" for at, u in disks())
    if name == "busctl":
        if "SetBrightness" in args:
            brightness(max(0, min(100, int(args[-1]))))
        return "yes" if "CanHibernate" in args and powrprof.IsPwrHibernateAllowed() else "org.freedesktop.Notifications windows"
    if name == "wallpaper.sh":
        return wallpaper(args[1] if args else None)
    if name == "find":
        return pictures(args[1])
    if name == "shelf.sh":
        return shelf(*args)
    if name == "rm":
        remove(args[1:])
        return ""
    if name == "canberra-gtk-play":
        user.MessageBeep(0x40)
        return ""
    if name == "gtk-launch":
        for u in args[1:]:
            shell.ShellExecuteW(None, None, args[0] if "\\" in args[0] else "shell:AppsFolder\\" + args[0], f'"{QUrl(u).toLocalFile() or u}"', None, 1)
        return ""
    return "" if name in ("cp", "gio", "shot.sh", "updates.sh", "setpriv", "wpctl", "nmcli", "python3") else None


def native(command):
    """(program, arguments as one string) for a line that is for a shell, else None."""
    return ("cmd.exe", f'/d /s /c "{command[2]}"') if command[:2] == ["sh", "-c"] else None


def line(command):
    """A line for a shell: the user's own, or the one that switches between light and dark."""
    flip = re.search(r"color-scheme prefer-(dark|light)", command)
    if flip:
        scheme(flip[1] == "dark")
    else:
        subprocess.Popen(command, shell=True, creationflags=subprocess.CREATE_NO_WINDOW)


# ================================================================ battery, network, sound

class BATTERY(Structure):
    _fields_ = [("plugged", c_byte), ("present", c_byte), ("charging", c_byte), ("discharging", c_byte), ("spare", c_byte * 4),
                ("most", DWORD), ("left", DWORD), ("rate", c_long), ("seconds", DWORD), ("low", DWORD), ("warn", DWORD)]


OVERLAYS = ["961cc777-2547-4f9d-8174-7d86181b8a7a", "00000000-0000-0000-0000-000000000000", "ded574b5-45a0-4f42-8737-46345c09c238"]


def asked(service, name, value):
    """Something the bar wants changed. True if it can be."""
    if name == "profile":
        # shortcut: not documented, though it is what the slider in Windows' own settings does. It raises AttributeError where it is missing.
        return says(powrprof, "PowerSetActiveOverlayScheme", c_long, GUID)(GUID(OVERLAYS[value])) == 0
    if name == "wifiEnabled":
        launch("ms-settings:network-wifi")
    return False


def network_name():
    """(name, strength) of the wireless network. Since Windows 11 24H2 the name needs the permission for the location."""
    wlan = ctypes.WinDLL("wlanapi")
    handle, version, some, data, size = wintypes.HANDLE(), DWORD(), c_void_p(), c_void_p(), DWORD()
    wlan.WlanFreeMemory.argtypes = [c_void_p]
    if wlan.WlanOpenHandle(2, None, byref(version), byref(handle)):
        return "", 0
    try:
        if wlan.WlanEnumInterfaces(handle, None, byref(some)) or not DWORD.from_address(some.value).value:
            return "", 0
        failed = wlan.WlanQueryInterface(handle, c_void_p(some.value + 8), 7, None, byref(size), byref(data), None)
        wlan.WlanFreeMemory(some)
        if failed:
            return "", 0
        raw = ctypes.string_at(data.value, 580)
        wlan.WlanFreeMemory(data)
        return raw[524:524 + min(32, raw[520])].decode("utf-8", "replace"), raw[576] / 100
    finally:
        wlan.WlanCloseHandle(handle, None)


class PROPERTY(Structure):
    _fields_ = [("set", GUID), ("n", DWORD)]


class Level(QObject):
    """Loudness of the speakers or the microphone that Windows uses now."""
    changed = Signal()

    def __init__(self, flow):
        super().__init__()
        self.flow, self.ident, self.name, self.end, self.now = flow, "", "", None, (0.0, False)

    def look(self, devices):
        """Reads it. True if it is another device than before."""
        try:
            device = devices.get(4, (c_int, c_int), self.flow, 1)
        except OSError:
            gone, self.end, self.ident = self.end is not None, None, ""
            return gone
        text = LPWSTR()
        device.ask(5, (POINTER(LPWSTR),), byref(text))
        ident = text.value
        ole.CoTaskMemFree(text)
        new = ident != self.ident
        if new:
            self.ident, self.name = ident, friendly(device)
            self.end = device.get(3, (c_void_p, DWORD, c_void_p), byref(GUID("5cdf2c82-841e-4546-9722-0cf74078229a")), 23, None)
        volume, muted = c_float(), BOOL()
        self.end.ask(9, (POINTER(c_float),), byref(volume))
        self.end.ask(15, (POINTER(BOOL),), byref(muted))
        if self.now != (volume.value, bool(muted.value)):
            self.now = (volume.value, bool(muted.value))
            self.changed.emit()
        return new

    def _volume(self, v):
        self.now = (min(1.0, max(0.0, v)), self.now[1])
        if self.end:
            self.end.ask(7, (c_float, c_void_p), self.now[0], None)
        self.changed.emit()

    def _mute(self, on):
        self.now = (self.now[0], on)
        if self.end:
            self.end.ask(14, (BOOL, c_void_p), on, None)
        self.changed.emit()

    volume = Property(float, lambda s: s.now[0], _volume, notify=changed)
    muted = Property(bool, lambda s: s.now[1], _mute, notify=changed)


def friendly(device):
    store = device.get(4, (DWORD,), 0)
    value = (c_ulonglong * 3)()
    store.ask(5, (c_void_p, c_void_p), byref(PROPERTY(GUID("a45c254e-df1c-4efd-8020-67d146a850e0"), 14)), byref(value))
    text = ctypes.wstring_at(value[1]) if value[0] & 0xffff == 31 else ""
    ole.PropVariantClear(byref(value))
    return text


class Node(QObject):
    """A sound device, with the names Quickshell's has."""

    def __init__(self, level, sink):
        super().__init__()
        self.level, self.sink = level, sink

    id = Property(int, lambda s: s.level.flow, constant=True)
    name = Property(str, lambda s: s.level.name, constant=True)
    description = Property(str, lambda s: s.level.name, constant=True)
    isSink = Property(bool, lambda s: s.sink, constant=True)
    isStream = Property(bool, lambda s: False, constant=True)
    audio = Property(QObject, lambda s: s.level, constant=True)
    properties = Property("QVariantMap", lambda s: {}, constant=True)


kept = []            # what Python must not throw away


def serve(made, app):
    battery, power, net, sound = made["Battery"], made["UPower"], made["Networking"], made["Pipewire"]

    def look_power():
        b = BATTERY()
        powrprof.CallNtPowerInformation(5, None, 0, byref(b), sizeof(b))
        there, unknown = bool(b.present and b.most), 0xffffffff
        rate = abs(b.rate) if b.rate != -0x80000000 else 0             # mW
        battery.put(isLaptopBattery=there, percentage=min(1.0, b.left / b.most) if there else 0.0, energyCapacity=b.most / 1000 if there else 0.0, changeRate=rate / 1000,
                    timeToEmpty=float(b.seconds) if b.discharging and b.seconds != unknown else 0.0, timeToFull=(b.most - b.left) / rate * 3600 if b.charging and rate else 0.0)
        power.put(onBattery=there and not b.plugged)
        now = GUID(OVERLAYS[1])
        try:
            says(powrprof, "PowerGetActualOverlayScheme", c_long, c_void_p)(byref(now))
            ident = str(UUID(bytes_le=bytes(now)))
            made["PowerProfiles"].put(hasPerformanceProfile=True, profile=OVERLAYS.index(ident) if ident in OVERLAYS else 1)
        except AttributeError:
            pass

    def look_net():
        row = online()
        wireless = bool(row and row.type == 71)
        name, strength = network_name() if wireless else ("", 0)
        found = [] if not row else [{"type": 1, "connected": True, "networks": {"values": [{"name": name or "Wi-Fi", "connected": True, "known": True, "security": 2, "signalStrength": strength or 1}]}}] if wireless \
            else [{"type": 2, "connected": True}]          # shortcut: a VPN counts as a cable; ask for the adapter under it if that misleads
        if found != net.devices._values:
            net.devices._set(found)
        net.put(wifiEnabled=wireless)

    levels = [Level(0), Level(1)]
    out = c_void_p()
    try:
        says(ole, "CoCreateInstance", ctypes.HRESULT, c_void_p, c_void_p, DWORD, c_void_p, POINTER(c_void_p))(
            byref(GUID("bcde0395-e52f-467c-8e3d-c4579291692e")), None, 23, byref(GUID("a95664d2-9614-4f35-a746-de8db63617e6")), byref(out))
        devices = Com(out)
    except OSError as e:
        print(f"no sound: {e}", file=sys.stderr)
        devices = None

    def look_sound():
        if [level.look(devices) for level in levels] != [False, False]:        # both are asked, whatever the first says
            nodes = [Node(level, not level.flow) if level.end else None for level in levels]
            kept[:] = [levels, *nodes]
            sound.nodes._set([n for n in nodes if n])
            sound.put(defaultAudioSink=nodes[0], defaultAudioSource=nodes[1])

    for every, look in ((5000, look_power), (5000, look_net), (700, look_sound if devices else None), (30, clicks)):
        if look:
            look()
            QTimer(app, interval=every, timeout=look).start()
