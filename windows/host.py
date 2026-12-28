#!/usr/bin/env python3
"""The bar without Quickshell: the same QML on plain Qt, for Windows.

This stands in for the part of Quickshell the bar uses. The types that are only QML are in qml/, those that need
the system are here, and what they ask Windows is in win.py. The Io types come from Emba's desktop host.
On Linux it runs too, with what Python can tell about the computer, so that the interface can be worked on there.

    python windows/host.py                    the bar
    python windows/host.py toggle home        a command for the bar that runs: toggle, act, set, get, shelf, ask, close (shell.qml has them), quit
    python windows/host.py --shot F [panel]   draws it once into the picture F, with that panel open, and ends
"""

import getpass
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

from PySide6.QtCore import (Property, QAbstractListModel, QByteArray, QFileSystemWatcher, QMetaObject, QModelIndex, QObject,
                            QProcess, QProcessEnvironment, QSize, Qt, QTimer, QUrl, Signal, Slot, Q_ARG, Q_RETURN_ARG, qInstallMessageHandler)
from PySide6.QtGui import QColor, QFontDatabase, QIcon, QImage, QPixmap
from PySide6.QtNetwork import QLocalServer, QLocalSocket
from PySide6.QtQml import (QJSValue, QmlAttached, QmlElement, QQmlApplicationEngine, QQmlComponent, QQmlEngine,
                           qmlRegisterSingletonInstance, qmlRegisterType)
from PySide6.QtQuick import QQuickImageProvider, QQuickWindow
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

APP = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent.parent))      # the first when it is installed
WINDOWS = os.name == "nt"
if WINDOWS:
    import win as system
else:
    import linux as system

QML_IMPORT_NAME = "HostWayland"
QML_IMPORT_MAJOR_VERSION = 1


def slashed(path):
    """A path the QML can put behind "file://": on Windows /C:/like/this."""
    p = str(path).replace("\\", "/")
    return "/" + p if re.match(r"[A-Za-z]:", p) else p


def plain(path):
    """And back."""
    return path[1:] if re.match(r"/[A-Za-z]:", path) else path


# ================================================================ Quickshell

class Values(QAbstractListModel):
    """A list for a Repeater that keeps what stays when it changes, like Quickshell's ScriptModel."""
    valuesChanged = Signal()

    def __init__(self, parent=None, values=()):
        super().__init__(parent)
        self._values = list(values)

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self._values)

    def data(self, index, role=0):
        return self._values[index.row()] if 0 <= index.row() < len(self._values) else None

    def roleNames(self):
        return {int(Qt.ItemDataRole.UserRole): QByteArray(b"modelData")}

    def _set(self, new):
        new, key = list(new or []), (lambda v: v.get(self._prop) if self._prop and isinstance(v, dict) else v)
        now = self._values
        want = [key(v) for v in new]
        for i in range(len(now) - 1, -1, -1):
            if key(now[i]) not in want:
                self.beginRemoveRows(QModelIndex(), i, i)
                del now[i]
                self.endRemoveRows()
        for i, v in enumerate(new):
            at = next((j for j in range(i, len(now)) if key(now[j]) == want[i]), None)
            if at is None:
                self.beginInsertRows(QModelIndex(), i, i)
                now.insert(i, v)
                self.endInsertRows()
            else:
                if at != i:
                    self.beginMoveRows(QModelIndex(), at, at, QModelIndex(), i)
                    now.insert(i, now.pop(at))
                    self.endMoveRows()
                if now[i] != v:
                    now[i] = v
                    self.dataChanged.emit(self.index(i), self.index(i))
        if len(now) > len(new):       # the same thing twice
            self.beginRemoveRows(QModelIndex(), len(new), len(now) - 1)
            del now[len(new):]
            self.endRemoveRows()
        self.valuesChanged.emit()

    _prop = ""
    values = Property("QVariantList", lambda s: s._values, _set, notify=valuesChanged)
    objectProp = Property(str, lambda s: s._prop, lambda s, v: setattr(s, "_prop", v))


class ColorQuantizer(QObject):
    """The colours of a picture: the average of each half, quarter and so on, cut where they differ most."""
    sourceChanged = Signal()
    colorsChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._source, self._colors, self._depth, self._size = QUrl(), [], 3, 64

    def _set_source(self, url):
        if url != self._source:
            self._source = url
            self.sourceChanged.emit()
            QTimer.singleShot(0, self._work)

    source = Property(QUrl, lambda s: s._source, _set_source, notify=sourceChanged)
    depth = Property(int, lambda s: s._depth, lambda s, v: setattr(s, "_depth", v))
    rescaleSize = Property(int, lambda s: s._size, lambda s, v: setattr(s, "_size", v))
    colors = Property("QVariantList", lambda s: s._colors, notify=colorsChanged)

    def _work(self):
        img = QImage(self._source.toLocalFile())
        found = []
        if not img.isNull():
            img = img.scaled(QSize(self._size, self._size), Qt.AspectRatioMode.KeepAspectRatio).convertToFormat(QImage.Format.Format_RGB888)
            raw, line = bytes(img.constBits()), img.bytesPerLine()
            boxes = [[tuple(raw[y * line + x * 3:y * line + x * 3 + 3]) for y in range(img.height()) for x in range(img.width())]]
            for _ in range(self._depth):
                halves = []
                for box in boxes:
                    side = max(range(3), key=lambda c: max(p[c] for p in box) - min(p[c] for p in box))
                    box.sort(key=lambda p: p[side])
                    halves += [h for h in (box[:len(box) // 2], box[len(box) // 2:]) if h]
                boxes = halves
            found = [QColor(*(sum(p[c] for p in box) // len(box) for c in range(3))) for box in boxes]
        self._colors = found
        self.colorsChanged.emit()


def _of(kind, name):
    return Property(kind, lambda s: s.about[name], constant=True)


class AppEntry(QObject):
    """An installed app, with the names Quickshell's DesktopEntry has."""

    def __init__(self, parent, **about):
        super().__init__(parent)
        self.about = {"id": "", "name": "", "genericName": "", "comment": "", "icon": "", "keywords": [], "categories": [], "noDisplay": False, "run": None, **about}

    id, name, genericName = _of(str, "id"), _of(str, "name"), _of(str, "genericName")
    comment, icon = _of(str, "comment"), _of(str, "icon")
    keywords, categories = _of("QVariantList", "keywords"), _of("QVariantList", "categories")
    noDisplay = _of(bool, "noDisplay")
    actions = Property("QVariantList", lambda s: [], constant=True)

    @Slot()
    def execute(self):
        system.launch(self.about["run"])


class DesktopEntries(QObject):
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._all = Values(self)
        self._by = {}
        self.read()

    def read(self):
        found = [AppEntry(self, **a) for a in system.apps()]
        self._by = {e.about["id"]: e for e in found}
        self._names = {}
        for e in found:
            for n in (e.about["id"], e.about["name"], *e.about.get("also", [])):
                self._names.setdefault(n.lower(), e)
        self._all._set(found)

    applications = Property(QObject, lambda s: s._all, constant=True)

    @Slot(str, result="QVariant")
    def byId(self, name):
        return self._by.get(name)

    @Slot(str, result="QVariant")
    def heuristicLookup(self, name):
        found = self._names.get(name.lower()) or self._names.get(system.short(name).lower())
        if not found and system.stranger(name):
            found = self._by[name] = self._names[name.lower()] = AppEntry(self, **system.stranger(name))
        return found


class Icons(QQuickImageProvider):
    """image://app/<icon>: the icon of an app, by the name system.icon() knows it by."""

    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Pixmap)

    def requestPixmap(self, name, size, wanted):
        side = max(wanted.width(), 16)
        return system.icon(QUrl.fromPercentEncoding(name.encode())).pixmap(QSize(side, side)) or QPixmap(1, 1)


class QuickshellApi(QObject):
    """The `Quickshell` singleton."""
    screensChanged = Signal()
    clipboardChanged = Signal()

    def __init__(self, app, root):
        super().__init__()
        self.app, self.root, self.screen_list = app, root, None
        app.clipboard().dataChanged.connect(self.clipboardChanged)
        app.screenAdded.connect(self.screensChanged)
        app.screenRemoved.connect(self.screensChanged)

    @Slot(str, result="QVariant")
    def env(self, name):
        return system.home().get(name, os.environ.get(name))

    @Slot("QVariantList")
    def execDetached(self, cmd):
        cmd = [str(c) for c in cmd]
        if system.answer(cmd) is not None:
            return
        if system.native(cmd):
            return system.line(cmd[2])
        if cmd[0] == "cp":            # Config keeps a settings file it cannot read before it writes a new one
            shutil.copy2(plain(cmd[-2]), plain(cmd[-1]))
            return
        try:
            subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                             **({"creationflags": subprocess.CREATE_NO_WINDOW} if WINDOWS else {"start_new_session": True}))
        except OSError as e:
            print(f"cannot run {cmd[0]}: {e.strerror}", file=sys.stderr)

    @Slot(str, result=str)
    def shellPath(self, name):
        return slashed(self.root / name)

    @Slot(str, result=str)
    @Slot(str, bool, result=str)
    def iconPath(self, name, check=False):
        return "" if system.icon(name).isNull() else "image://app/" + bytes(QUrl.toPercentEncoding(name)).decode()

    # Qt Quick wants its own kind of screen, which only QML can get at.
    def _screens(self):
        all_ = self.screen_list.property("all")
        return [all_.at(i) for i in range(all_.count())]

    screens = Property("QVariantList", _screens, notify=screensChanged)
    clipboardText = Property(str, lambda s: s.app.clipboard().text(), lambda s, t: s.app.clipboard().setText(t), notify=clipboardChanged)


class Panels(QObject):
    """What PanelWindow.qml needs done to its windows."""
    insetsChanged = Signal()

    def __init__(self):
        super().__init__()
        self._insets = {}
        self._timer = QTimer(self, interval=2000, timeout=lambda: [self._inset(w, i) for w, i in system.moved()])
        self._timer.start()

    insets = Property("QVariantMap", lambda s: s._insets, notify=insetsChanged)

    def _inset(self, window, inset):
        new = {**self._insets, window.screen().name(): [0, inset] if window.property("low") else [inset, 0]}
        if new != self._insets:
            self._insets = new
            self.insetsChanged.emit()

    @Slot(QQuickWindow)
    def add(self, window):
        system.window_added(window)

    @Slot(QQuickWindow, "QVariant")
    def mask(self, window, places):
        if isinstance(places, QJSValue):
            places = places.toVariant()
        system.window_mask(window, places)

    @Slot(QQuickWindow, int, bool)
    def reserve(self, window, height, bottom):
        window.setProperty("low", bottom)
        inset = system.window_reserve(window, height, bottom)
        if inset is not None:         # a panel keeps no strip, and has nothing to say about the bar's
            self._inset(window, inset)

    @Slot(bool)
    def stayAwake(self, on):
        system.stay_awake(on)


# ================================================================ Quickshell.Wayland

class Layer(QObject):
    """WlrLayershell.keyboardFocus: a panel that is opened takes the keyboard."""

    def __init__(self, window):
        super().__init__(window)
        self._focus = 0

    def _set_focus(self, how):
        self._focus = how
        QTimer.singleShot(0, self, lambda: system.window_focus(self.parent(), self._focus == 1))

    namespace = Property(str, lambda s: "", lambda s, v: None)
    layer = Property(int, lambda s: 2, lambda s, v: None)
    keyboardFocus = Property(int, lambda s: s._focus, _set_focus)


@QmlElement
@QmlAttached(Layer)
class WlrLayershell(QObject):
    @staticmethod
    def qmlAttachedProperties(cls, window):
        return Layer(window)


class Behind(QObject):
    blurRegion = Property(QObject, lambda s: None, lambda s, v: None)


@QmlElement
@QmlAttached(Behind)
class BackgroundEffect(QObject):
    @staticmethod
    def qmlAttachedProperties(cls, window):
        return Behind(window)


@QmlElement
class IdleMonitor(QObject):
    """Whether nobody has touched the computer for `timeout` seconds."""
    idleChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._after, self._on, self._idle = 120, True, False
        self._timer = QTimer(self, interval=10000, timeout=self._look)
        self._timer.start()

    def _look(self):
        idle = self._on and system.idle_seconds() >= self._after
        if idle != self._idle:
            self._idle = idle
            self.idleChanged.emit()

    timeout = Property(int, lambda s: s._after, lambda s, v: setattr(s, "_after", v))
    enabled = Property(bool, lambda s: s._on, lambda s, v: setattr(s, "_on", v))
    respectInhibitors = Property(bool, lambda s: False, lambda s, v: None)
    isIdle = Property(bool, lambda s: s._idle, notify=idleChanged)


# ================================================================ Quickshell.Io

class SplitParser(QObject):
    read = Signal(str, arguments=["data"])

    def __init__(self, parent=None):
        super().__init__(parent)
        self._marker, self._buf = "\n", ""

    splitMarker = Property(str, lambda s: s._marker, lambda s, m: setattr(s, "_marker", m or "\n"))

    def begin(self):
        self._buf = ""

    def feed(self, text):
        self._buf += text
        while self._marker in self._buf:
            line, self._buf = self._buf.split(self._marker, 1)
            self.read.emit(line.rstrip("\r"))

    def finish(self):
        if self._buf:
            line, self._buf = self._buf, ""
            self.read.emit(line)


class StdioCollector(QObject):
    textChanged = Signal()
    streamFinished = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._text = ""

    text = Property(str, lambda s: s._text, notify=textChanged)
    waitForEnd = Property(bool, lambda s: True, lambda s, v: None)

    def begin(self):
        self._text = ""

    def feed(self, text):
        self._text += text

    def finish(self):
        self.textChanged.emit()
        self.streamFinished.emit()


class Process(QObject):
    runningChanged = Signal()
    commandChanged = Signal()
    started = Signal()
    exited = Signal(int, int, arguments=["exitCode", "exitStatus"])

    def __init__(self, parent=None):
        super().__init__(parent)
        self._command, self._cwd, self._env = [], "", {}
        self._stdout = self._stderr = self._proc = None
        self._want = False

    def _set_command(self, c):
        self._command = [str(x) for x in (c or [])]
        self.commandChanged.emit()
        self._soon()

    def _set_running(self, on):
        if on != self._want:
            self._want = on
            self.runningChanged.emit()
            self._soon()

    def _soon(self):
        QTimer.singleShot(0, self, self._settle)     # `running` may be set before `command`

    def _settle(self):
        if self._want and self._proc is None and self._command:
            self._start()
        elif not self._want and self._proc is not None:
            self._proc.kill()

    command = Property("QVariantList", lambda s: s._command, _set_command, notify=commandChanged)
    running = Property(bool, lambda s: s._want, _set_running, notify=runningChanged)
    workingDirectory = Property(str, lambda s: s._cwd, lambda s, v: setattr(s, "_cwd", v or ""))
    environment = Property("QVariantMap", lambda s: s._env, lambda s, v: setattr(s, "_env", dict(v or {})))
    stdout = Property(QObject, lambda s: s._stdout, lambda s, v: setattr(s, "_stdout", v))
    stderr = Property(QObject, lambda s: s._stderr, lambda s, v: setattr(s, "_stderr", v))
    stdinEnabled = Property(bool, lambda s: True, lambda s, v: None)

    @Slot(str)
    def write(self, text):
        if self._proc is not None:
            self._proc.write(text.encode())

    @Slot(int)
    def signal(self, _):
        if self._proc is not None:
            self._proc.terminate()

    def _start(self):
        for parser in (self._stdout, self._stderr):
            if parser is not None:
                parser.begin()
        p = self._proc = QProcess(self)
        answer = system.answer(self._command)        # what a script does on Linux may be a function here
        if answer is not None:
            if self._stdout is not None:
                self._stdout.feed(answer)
            return self._done(p, 0, 0)
        if self._env:
            env = QProcessEnvironment.systemEnvironment()
            for k, v in self._env.items():
                env.insert(k, "" if v is None else str(v))
            p.setProcessEnvironment(env)
        if self._cwd and Path(plain(self._cwd)).is_dir():
            p.setWorkingDirectory(plain(self._cwd))
        p.readyReadStandardOutput.connect(lambda: self._feed(self._stdout, p.readAllStandardOutput()))
        p.readyReadStandardError.connect(lambda: self._feed(self._stderr, p.readAllStandardError()))
        p.finished.connect(lambda code, status: self._done(p, code, int(status.value)))
        p.errorOccurred.connect(lambda e: self._done(p, 127, 1) if e == QProcess.ProcessError.FailedToStart else None)
        raw = system.native(self._command)
        if raw:
            p.setProgram(raw[0])
            p.setNativeArguments(raw[1])
            p.start()
        else:
            p.start(shutil.which(self._command[0]) or self._command[0], self._command[1:])
        self.started.emit()

    @staticmethod
    def _feed(parser, data):
        if parser is not None:
            parser.feed(bytes(data).decode(errors="replace"))

    def _done(self, p, code, status):
        if self._proc is not p:
            return
        try:
            if p.isOpen():
                self._feed(self._stdout, p.readAllStandardOutput())
                self._feed(self._stderr, p.readAllStandardError())
        except RuntimeError:          # the bar is ending and Qt has already freed the process
            return
        self._proc, self._want = None, False
        for parser in (self._stdout, self._stderr):
            if parser is not None:
                parser.finish()
        p.deleteLater()
        self.runningChanged.emit()
        self.exited.emit(code, status)


class FileView(QObject):
    pathChanged = Signal()
    loaded = Signal()
    loadFailed = Signal(int, arguments=["error"])
    fileChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._path = self._text = ""
        self._watch = self._pending = False
        self._watcher = None

    def _set_path(self, p):
        if p != self._path:
            self._path = p
            self.pathChanged.emit()
            self._rewatch()
            self.reload()

    def _set_watch(self, on):
        self._watch = on
        self._rewatch()

    path = Property(str, lambda s: s._path, _set_path, notify=pathChanged)
    watchChanges = Property(bool, lambda s: s._watch, _set_watch)
    # Asking for the text always waits for it, and it is always written in one piece.
    printErrors = Property(bool, lambda s: False, lambda s, v: None)
    atomicWrites = Property(bool, lambda s: True, lambda s, v: None)
    blockLoading = Property(bool, lambda s: True, lambda s, v: None)
    blockAllReads = Property(bool, lambda s: True, lambda s, v: None)

    def _rewatch(self):
        if not self._watch or not self._path:
            return
        if self._watcher is None:
            self._watcher = QFileSystemWatcher(self)
            self._watcher.fileChanged.connect(self._changed)
            self._watcher.directoryChanged.connect(self._changed)
        old = self._watcher.files() + self._watcher.directories()
        if old:
            self._watcher.removePaths(old)
        target = Path(plain(self._path))
        there = target if target.exists() else target.parent
        if there.exists():
            self._watcher.addPath(str(there))

    def _changed(self, _):
        self._rewatch()               # a file that was replaced is no longer watched
        self.fileChanged.emit()

    @Slot()
    def reload(self):
        if self._path and not self._pending:
            self._pending = True
            QTimer.singleShot(0, self, self._load)

    def _load(self):
        if not self._pending:
            return
        self._pending = False
        made = system.pretend(self._path)            # /proc/stat and its like
        try:
            self._text = Path(plain(self._path)).read_text(encoding="utf-8") if made is None else made
        except (OSError, UnicodeDecodeError):
            self.loadFailed.emit(1)
            return
        self.loaded.emit()

    @Slot(result=str)
    def text(self):
        self._load()
        return self._text

    @Slot(str)
    def setText(self, text):
        target = Path(plain(self._path))
        target.parent.mkdir(parents=True, exist_ok=True)
        part = target.with_name(target.name + ".part")
        part.write_text(text, encoding="utf-8")
        os.replace(part, target)
        self._text = text
        self._rewatch()


def pipe(path):
    """Qt names a pipe of Windows without the part that all of them have."""
    return path.removeprefix("\\\\.\\pipe\\")


class Socket(QObject):
    """One end of a connection: one that SocketServer took, or its own to `path`."""
    connectedChanged = Signal()
    error = Signal(int, arguments=["error"])

    def __init__(self, parent=None):
        super().__init__(parent)
        self._sock = self._parser = None
        self._path = ""

    def _attach(self, sock):
        self._sock = sock
        sock.readyRead.connect(lambda: self._parser and self._parser.feed(bytes(sock.readAll()).decode(errors="replace")))
        sock.disconnected.connect(self._gone)
        self.connectedChanged.emit()

    def _gone(self):
        if self._sock is not None:
            self._sock = None
            self.connectedChanged.emit()
            if not self._path:
                self.deleteLater()

    def _set_connected(self, on):
        if not on and self._sock is not None:
            self._sock.disconnectFromServer()
        elif on and self._sock is None and self._path:
            sock = QLocalSocket(self)
            sock.connected.connect(lambda: self._attach(sock))
            sock.errorOccurred.connect(lambda e: self._sock is None and self.error.emit(int(e.value)))
            sock.connectToServer(pipe(self._path))

    connected = Property(bool, lambda s: s._sock is not None, _set_connected, notify=connectedChanged)
    parser = Property(QObject, lambda s: s._parser, lambda s, p: setattr(s, "_parser", p))
    path = Property(str, lambda s: s._path, lambda s, p: setattr(s, "_path", p))

    @Slot(str)
    def write(self, text):
        if self._sock is not None:
            self._sock.write(text.encode())

    @Slot()
    def flush(self):
        if self._sock is not None:
            self._sock.flush()


class SocketServer(QObject):
    activeChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._path, self._active, self._handler, self._server = "", False, None, None

    def _set_path(self, p):
        self._path = p
        self._listen()

    def _set_active(self, on):
        if on != self._active:
            self._active = on
            self._listen()
            self.activeChanged.emit()

    path = Property(str, lambda s: s._path, _set_path)
    active = Property(bool, lambda s: s._active, _set_active, notify=activeChanged)
    handler = Property(QQmlComponent, lambda s: s._handler, lambda s, c: setattr(s, "_handler", c))

    def _listen(self):
        if self._server is not None and not self._active:
            self._server.close()
            self._server = None
        if not (self._active and self._path) or self._server is not None:
            return
        self._server = QLocalServer(self)
        self._server.setSocketOptions(QLocalServer.SocketOption.UserAccessOption)
        self._server.newConnection.connect(self._accept)
        if not self._server.listen(pipe(self._path)):      # another program has it: it stays there
            print(f"cannot listen on {self._path}: {self._server.errorString()}", file=sys.stderr)

    def _accept(self):
        while self._server.hasPendingConnections():
            sock = self._server.nextPendingConnection()
            if self._handler is None:
                sock.disconnectFromServer()
                continue
            end = self._handler.beginCreate(QQmlEngine.contextForObject(self))
            end.setParent(self)
            end._attach(sock)
            self._handler.completeCreate()


class IpcHandler(QObject):
    """The functions that `baaaar toggle home` and the like call; see tell() and listen()."""
    here = None

    def __init__(self, parent=None):
        super().__init__(parent)
        IpcHandler.here = self

    target = Property(str, lambda s: "baaaar", lambda s, t: None)

    def call(self, name, *args):
        """Runs a function of the QML object and returns what it says, or raises LookupError."""
        meta = self.metaObject()
        for i in range(IpcHandler.staticMetaObject.methodCount(), meta.methodCount()):
            m = meta.method(i)
            if bytes(m.name()).decode() == name and m.parameterCount() == len(args):
                if m.typeName() == "QString":
                    return QMetaObject.invokeMethod(self, name, Qt.ConnectionType.DirectConnection, Q_RETURN_ARG(str), *(Q_ARG(str, a) for a in args))
                QMetaObject.invokeMethod(self, name, Qt.ConnectionType.DirectConnection, *(Q_ARG(str, a) for a in args))
                return ""
        raise LookupError(f"no such command: {' '.join([name, *args])}")


PIPE = f"baaaar-control-{getpass.getuser()}"


def tell(args):
    """Hands a command to the bar that is running. Its answer, or None if none is."""
    sock = QLocalSocket()
    sock.connectToServer(PIPE)
    if not sock.waitForConnected(500):
        return None
    sock.write(json.dumps(args).encode() + b"\n")
    sock.waitForBytesWritten(1000)
    while not sock.canReadLine():
        if not sock.waitForReadyRead(5000):
            return {"error": "the bar does not answer"}
    return json.loads(bytes(sock.readLine()))


def listen(app):
    server = QLocalServer(app)
    server.setSocketOptions(QLocalServer.SocketOption.UserAccessOption)
    QLocalServer.removeServer(PIPE)      # tell() found nobody, so what is left there is from a bar that crashed

    def take():
        sock = server.nextPendingConnection()
        sock.disconnected.connect(sock.deleteLater)

        def hear():
            if not sock.canReadLine():
                return
            try:
                name, *args = json.loads(bytes(sock.readLine()))
                if name == "quit":
                    QTimer.singleShot(50, app.quit)
                    name, args = "close", []
                said = {"said": IpcHandler.here.call(str(name), *map(str, args))}
            except (LookupError, ValueError, TypeError, AttributeError) as e:
                said = {"error": str(e)}
            sock.write(json.dumps(said).encode() + b"\n")
            sock.flush()
        sock.readyRead.connect(hear)
    server.newConnection.connect(take)
    if not server.listen(PIPE):
        print(f"no commands: {server.errorString()}", file=sys.stderr)


# ================================================================ the services

def service(name, **fields):
    """A singleton with these properties: {name: (type, value)}. system.serve() changes them with put()."""
    body = {"changed": Signal(), "now": None}
    for n, (kind, _) in fields.items():
        def write(self, v, n=n):
            if self.now[n] != v and system.asked(name, n, v):
                self.put(**{n: v})
        body[n] = Property(kind, lambda self, n=n: self.now[n], write, notify=body["changed"])

    def put(self, **new):
        if any(self.now[k] != v for k, v in new.items()):
            self.now.update(new)
            self.changed.emit()
    body["put"] = put
    one = type(name, (QObject,), body)()
    one.now = {n: v() if callable(v) else v for n, (_, v) in fields.items()}
    return one


def services():
    battery = service("Battery", isLaptopBattery=(bool, False), percentage=(float, 0.0), timeToEmpty=(float, 0.0), timeToFull=(float, 0.0), energyCapacity=(float, 0.0),
                      changeRate=(float, 0.0), healthSupported=(bool, False), healthPercentage=(float, 0.0))
    made = {
        "UPower": service("UPower", displayDevice=(QObject, battery), onBattery=(bool, False), devices=(QObject, Values)),
        "PowerProfiles": service("PowerProfiles", profile=(int, 1), hasPerformanceProfile=(bool, False)),
        "Networking": service("Networking", devices=(QObject, Values), wifiEnabled=(bool, False)),
        "Bluetooth": service("Bluetooth", defaultAdapter=(QObject, None), devices=(QObject, Values)),
        "Mpris": service("Mpris", players=(QObject, Values)),
        "Pipewire": service("Pipewire", nodes=(QObject, Values), defaultAudioSink=(QObject, None), defaultAudioSource=(QObject, None)),
        "SystemTray": service("SystemTray", items=(QObject, Values)),
    }
    made["Battery"] = battery
    return made


# ================================================================ start

def stage():
    """The bar's files under the name they import each other by, `qs`, with the ones that differ here over them."""
    root = Path(tempfile.gettempdir()) / f"baaaar-qml-{getpass.getuser()}-{os.getpid()}"
    qs = root / "qs"
    for part in ("core", "ui", "modules", "panels", "shaders", "agents", "assets"):
        shutil.copytree(APP / part, qs / part)
    shutil.copytree(APP / "windows" / "core", qs / "core", dirs_exist_ok=True)
    for name in ("Bar.qml", "shell.qml"):
        shutil.copy2(APP / name, qs / name)
    for part in ("core", "ui"):
        lines = [f"module qs.{part}"]
        for f in sorted((qs / part).glob("*.qml")):
            alone = "singleton " if re.search(r"^pragma Singleton", f.read_text(encoding="utf-8"), re.M) else ""
            lines.append(f"{alone}{f.stem} 1.0 {f.name}")
        (qs / part / "qmldir").write_text("\n".join(lines) + "\n", encoding="utf-8")
    return root


def main():
    args = sys.argv[1:]
    shot, opened = (args + [None])[1:3] if args[:1] == ["--shot"] else (None, None)
    if not shot:
        said = tell(args or ["close"])      # without a command: is there one?
        if args or said:              # a command, or the bar is already there
            print((said or {}).get("said", ""), end="")
            error = "the bar is not running" if said is None else said.get("error")
            return print(error, file=sys.stderr) or 1 if error else 0
    if sys.stdout is None:            # an installed bar has no console; what goes wrong is to be found somewhere
        sys.stdout = sys.stderr = open(Path(tempfile.gettempdir()) / "baaaar-log.txt", "w", buffering=1, encoding="utf-8")
        qInstallMessageHandler(lambda kind, context, text: print(text))
    QApplication.setHighDpiScaleFactorRoundingPolicy(Qt.HighDpiScaleFactorRoundingPolicy.PassThrough)
    app = QApplication(sys.argv[:1])
    app.setQuitOnLastWindowClosed(False)
    app.setWindowIcon(QIcon(str(APP / "assets" / "logo.svg")))
    for font in (APP / "windows" / "fonts").glob("*.ttf"):
        QFontDatabase.addApplicationFont(str(font))
    root = stage()

    api, entries, panels, wins = QuickshellApi(app, root / "qs"), DesktopEntries(), Panels(), system.Windows()
    for name, one in (("Quickshell", api), ("DesktopEntries", entries), ("Panels", panels), ("Windows", wins)):
        qmlRegisterSingletonInstance(type(one), "Host", 1, 0, name, one)
    for cls, name in ((Values, "ScriptModel"), (ColorQuantizer, "ColorQuantizer")):
        qmlRegisterType(cls, "Host", 1, 0, name)
    for cls in (Process, StdioCollector, SplitParser, FileView, SocketServer, Socket, IpcHandler):
        qmlRegisterType(cls, "HostIo", 1, 0, cls.__name__)
    made = services()
    for module, names in {"UPower": ["UPower", "PowerProfiles"], "Networking": ["Networking"], "Bluetooth": ["Bluetooth"], "Mpris": ["Mpris"],
                          "Pipewire": ["Pipewire"], "SystemTray": ["SystemTray"]}.items():
        for n in names:
            qmlRegisterSingletonInstance(type(made[n]), "Host" + module, 1, 0, n, made[n])
    system.serve(made, app)

    engine = QQmlApplicationEngine()
    engine.addImageProvider("app", Icons())
    engine.addImportPath(str(APP / "windows" / "qml"))
    engine.addImportPath(str(root))
    seer = QQmlComponent(engine)
    seer.setData(b"import QtQuick\nQtObject { property var all: Application.screens }", QUrl())
    api.screen_list = seer.create()
    engine.load(str(root / "qs" / "shell.qml"))
    if not engine.rootObjects():
        return 1
    app.aboutToQuit.connect(system.leave)
    if not shot:
        listen(app)
        if WINDOWS:
            threading.Thread(target=system.warm, args=([e.about["icon"] for e in list(entries._by.values())],), daemon=True).start()
            # The way to end a program that has no window of its own.
            tray, menu = QSystemTrayIcon(app.windowIcon(), app), QMenu()
            menu.addAction("Settings", lambda: IpcHandler.here.call("toggle", "settings"))
            menu.addAction("Quit", app.quit)
            tray.setContextMenu(menu)
            tray.show()
    else:
        if opened:
            QTimer.singleShot(1500, lambda: IpcHandler.here.call("toggle", opened))

        def draw():
            for i, w in enumerate(w for w in app.allWindows() if isinstance(w, QQuickWindow) and w.isVisible()):
                w.grabWindow().save(shot if not i else re.sub(r"(\.\w+)$", rf"-{i}\1", shot))
            app.quit()
        QTimer.singleShot(int(os.environ.get("BAAAAR_SHOT_AFTER", "5000")), draw)
    code = app.exec()
    shutil.rmtree(root, ignore_errors=True)
    os._exit(code)                    # taking the QML apart piece by piece only makes it complain about the pieces that are gone


if __name__ == "__main__":
    sys.exit(main())
