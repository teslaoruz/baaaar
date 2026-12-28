# baaaar: plan and state

A standalone desktop bar: niri, Hyprland and KDE now, Windows being tried, macOS later. Inspired by
[Smooth](https://github.com/fursonek/smooth) (Windows only, GPL-3.0), not a copy: own design, more options.
It must not need Noctalia. Everything can be changed: colours, surface, order, arrangement, motion.

## Decisions
- Quickshell/QML. The interface reads only from the singletons in `core/`.
  Quickshell does not run on Windows or macOS. There `windows/host.py` stands in for it on plain Qt: the types that are only QML are in
  `windows/qml/`, `win.py` asks Windows, `linux.py` is just enough to work on the interface here. Everything else is shared.
  A new shell script in the QML needs an answer in `SCRIPTS` in `win.py`; `test_host.py` notices when one is missing.
- Windows and workspaces come from generic Wayland protocols (probed: niri, Hyprland). KWin has no public window list,
  so `core/kde.py` loads a KWin script that reports over D-Bus.
- Settings: `~/.config/baaaar/config.json` holds only what differs from `DEFAULTS` in `core/logic.js`. The settings panel is
  generated from `OPTIONS` there. `LOOKS` are one-click presets, `PALETTES` the colour sets.
- Weather and lyrics stay off until switched on, because they send a town or song names to a server.
- The mascot is the sheep of the logo (`assets/logo.svg`, `ui/Sheep.qml`). On the bar it looks over the edge (`reach` of a module: how far it
  sticks out) and sits on its neighbour (`rides`: no place of its own), because a place under it would be empty. It is the companion's face and still a tool: no games, no feeding. Its dot means something (amber needs you, green is done)
  or is not there. It speaks up only when something needs an answer, ended while nobody looked, or was asked for.
- Agents: `agents/emba-hook`, `hooks.py` and `opencode.js` come from [Emba](https://github.com/teslaoruz/emba) and speak its
  protocol: one JSON line per event to `$XDG_RUNTIME_DIR/emba.sock`, a permission request waits for one line back, a closed
  connection leaves it to the terminal. `core/Agents.qml` listens. Fixes to the hook belong in both places.
- Hooks are only installed when Connect is pressed. Without them sessions come from claude-tray's status file, without answers.
- Few things at once: status is one module, the rest is tucked behind the arrow (`bar.tucked`, module `more`). A module with
  `urgent` shows itself while tucked. New modules go behind the arrow by default.
- Nothing moves under the pointer: text never sets the size of an island (fixed widths for song, title, workspaces), messages float over
  the bar, nothing unfolds on hover by default, and `L.hold` keeps the island under the pointer where it is while others change.
- One icon language: Material Symbols Rounded, filled, 18 px on the bar. Apps of all shapes stand on the same tile (`ui/Plate.qml`).
- Colour `duo`: icons in the colour of the text, the wallpaper's accent only for what is on or in front. No bounce.
- The companion's brain is the installed `claude` in print mode, cut off from the user's own setup (`core/ask.sh`), without tools
  except `Read` for a file handed to it and `WebSearch` when none was. What it wants done comes as `[[...]]` lines; `L.orders` and `L.tame` in
  `core/logic.js` decide what is allowed. Never let it set text, commands or its own brain settings.
- The shelf keeps paths, not files. Only copies it made itself (`~/.local/share/baaaar/shelf`) are ever thrown away, into the bin.
- Shut down, restart and log out always take two presses, wherever they are.
- Notifications are served only if no other program does (`services.notifications: auto`, checked after 8 s).

## State
Works on niri (daily use), nested Hyprland and a virtual KWin. Not yet used in a real Plasma session.

## How it is put together
- `Bar.qml`: a window of constant height per screen, islands placed by `L.place`. Panels and agents' questions have a full-screen window of
  their own that exists only while one is open; its input mask leaves the bar free. `ui/Pop.qml` holds the messages over the bar.
  Never anchor all four edges of the bar's window: that drops the exclusive zone.
- `modules/<name>.qml` for every name in `MODULES`, `panels/<name>.qml` for every panel, `ui/` for the parts.
- `install.sh` writes the user service. `KillMode=process`, or programs started from the bar would die with it.

## Gotchas
- `ToplevelManager`, `WindowManager` and `DesktopEntries` fill in late: touch them at start, read them through bindings.
- Hyprland reports `canActivate: false` for workspaces, so `Wm.go` uses `hyprctl` there. Its config is Lua now, also with `-c`.
- `kwin_wayland` is killed when started from a shell with a real-time limit of 0. Use
  `systemd-run --user --pipe --wait dbus-run-session -- kwin_wayland --virtual ...`.
- A laptop with two graphics cards has two backlights: `amdgpu_bl1` is the right one there, `nvidia_0` is not.
- Noctalia shows its own volume popup, so the pill's would be a second one.
- Icons must not load asynchronously: KDE's icon loader crashes when two threads ask it at once.
- In QML an id hides a property of the same name: `id: drag` in a MouseArea broke its own `drag.active`.
- A list that went through a `model` is no longer an `Array`: `Array.isArray` says false.
- The desktop is found by `XDG_CURRENT_DESKTOP` first: socket variables of an earlier session stay in systemd's environment.
- Qt hands over dropped files through xdg-document-portal and gives an empty list without it, even if `text/uri-list` is offered.
- A drop must be accepted as a copy (`Qt.CopyAction`) on enter and on every move, or file managers may move the file.
- `SplitParser` can leave a line break in front of a line when two follow each other: trim.
- `QsMenuOpener`: letting go of a menu empties its submenus. Keep one opener per level.
- QML's JavaScript has no `??=` and no `matchAll`, but node has: `test.mjs` does not notice. `parent` is undefined inside a `GradientStop`.
- `qs ipc call` takes an argument that ends in `]` apart; a space at the end prevents it.
- Anything that moves all the time redraws the whole bar at the screen's rate: a 5 px breathing dot cost 20 % of a core at 165 Hz.
  Use a slow `Timer` with rests, like `ui/Mark.qml`. Gauges do not glide: a 0.6 s
  glide every 2 s cost 5 % of a core. One redraw a second costs about 0.3 % of a core, so count redraws first. Lyrics step word by word and the
  sound wave (12 a second, 3 %) is off. Nested: 0 to 0.3 % at rest, 0.6 % with music and lyrics (13 % before), about 1 % with an agent.
  At rest is not in use: 40 minutes of real use came to 1.7 % on average, minutes full of opening panels to over 6 %.
- The cost in use is the number of frames, 1.5 to 3 ms each. So `ui/Spring.qml` is a 16 ms `Timer`, not a `FrameAnimation` (165 a second here), and
  highlights, tips and underlines appear at once: a fade on hover costs ten frames for every item the mouse passes. `QSG_RENDER_TIMING=1`
  counts frames, `QSG_RENDERER_DEBUG=change` says what caused them.
- Graphics memory is ordinary memory on a laptop without its own and in none of the usual numbers: read `drm-resident-*` in `/proc/PID/fdinfo`.
  Mesa keeps freed buffers until another one is freed, so `purge` in `Bar.qml` shows and hides an unseen picture after a panel closed.
  A small atlas and no driver threads (`shell.qml`) save about 30 MB more after panels were used.
- Tried and dropped: Vulkan (7 to 12 MB less in the process, 140 MB more graphics memory), a disk cache of compiled QML, the JIT, another platform theme.
- Compare versions only within one run: the processor's speed changes with the charger, and results with it.
- Memory: Quickshell uses jemalloc, which takes 2 MB blocks when huge pages are "always". `run.sh` sets `MALLOC_CONF` (read before
  main, so a pragma is too late). An empty Quickshell window needs 34 MB of its own, the bar about 60, and 85 to 95 once every panel was
  open: the code of a panel stays. `QV4_FORCE_INTERPRETER` and no `UseQApplication` save a few MB. Do not compare single runs: they differ by 7 MB.
  `__EGL_VENDOR_LIBRARY_FILENAMES` keeps NVIDIA's driver out on hybrid laptops; it is a pragma,
  because pragmas do not reach the programs the bar starts, and a game must still find NVIDIA.
- Filled Material Symbols need `Text.NativeRendering`: their parts overlap and Qt's own drawing leaves holes.
- Nested test sessions leave xdg-desktop-portal and ksecretd behind, 130 MB each time. Stop them after every run.
- Changing `Agents.seen` rebuilds the session lists: a click handler inside one must take what it needs into locals first.
- Testing in a nested session with a private session bus still reaches the real Bluetooth, Wi-Fi and power profile over the
  system bus. Put `xdg-dbus-proxy --filter` with only `Get*` calls in between.
- A layer window that changes its size makes the whole bar jump on Hyprland, because the change is animated. That is why panels have their own window.
- A clock that ends its own timer is a binding loop if its precision depends on that timer: `Sys.counting` follows a moment later.
- `bar.screens` names screens: with none of them plugged in, the bar shows on all.
- In an Image, two missing files in a row give the same status and no signal: `ui/Face.qml` also looks when the source changes.
- A nested niri draws only while its window is visible. Hidden, screenshots hang for seconds and panels seem to be missing.
