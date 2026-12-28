# Bar

A desktop bar for Linux that works on its own: niri, Hyprland and KDE Plasma. Every colour, shape, size, position
and animation can be changed, from a settings window or one JSON file.

Inspired by [Smooth](https://github.com/fursonek/smooth), a bar for Windows. Two small functions in `core/logic.js`, `spring` and `accent`, are
adapted from its `motion` and `shapes` crates, which are under the MIT licence ([notice](licenses/smooth-MIT.txt)).

## What is on it
- **An arrow** for what you rarely need: parts tucked behind it come out with a click, or by themselves when they matter (the other
  keyboard layout, a full disk, something on the shelf). Right-click a part: "Tuck behind the arrow" or "Always show".
- **Pill** in the middle, there only when it has something to show: music with lyrics that follow the singing, a timer, a recording.
  Its width stays the same whatever the song says (Settings > Layout > Pill: "Width of the song").
- **Messages** (notifications, volume, keyboard) float over the bar and move nothing on it.
- **Modules**: start button, workspaces, apps (pin, open, group, drop a file on one to open it), processor, memory,
  graphics, temperature, disk, network speed, network, Bluetooth, volume, microphone, brightness, battery, clock,
  weather, window title, tray, keyboard layout, notifications, to-do, updates, Caps Lock, "microphone in use",
  Claude limits, spaces and lines, and your own.
- **Buttons** for one thing each: clipboard, capture, wallpaper, emoji, colour picker, record, dark, night light, stay
  awake, quiet, focus timer, power profile, lock, sleep, log out, restart, shut down.
- **Start menu**: favourites, categories, search in apps, windows and actions, sums and units, `:` for emoji, `>` for a command.
- **Shelf**: drop files, pictures, links or words on it and drag them out again somewhere else, or copy and paste them.
  Files stay where they are (or are copied, if you choose so). Removing one from the shelf never deletes your file.
- **Companion**: a small ring in the corner, one piece for each coding agent that runs. Amber: one needs you, green: one is
  done. Allow, deny or answer from the bar, go to an agent's terminal, see what each is doing. It also answers questions, looks
  at a part of the screen or a file, searches the web, sets reminders, remembers what you tell it and changes the bar.
- **Panels**: home (music, timer, to-do, calendar, screen time), quick settings, system, weather, clipboard history,
  screenshots and recording, wallpapers, power, settings.

## Install
Needs [Quickshell](https://quickshell.org), Python and the font Material Symbols Rounded (Outlined and Sharp can be chosen).
Optional, each for its own part: `cava` (sound wave, off by default because it draws all the time), NetworkManager, BlueZ, power-profiles-daemon, `wl-clipboard`
(clipboard, shelf), `grim` and `slurp` (screenshots), `swappy` or `satty` (drawing on them), `tesseract` with a language
(copy text from the screen), `wf-recorder` or `gpu-screen-recorder`, `hyprpicker`, `wlsunset`, `hyprsunset` or
`gammastep` (night light), xdg-desktop-portal (dropping files on the bar), Claude Code (the companion's answers),
python-gobject (KDE only). What is missing is left out or says so.

    ./install.sh      # starts with every session, as the user service "baaaar"
    ./uninstall.sh    # removes it, keeps your settings

If Noctalia is installed, its bar, notifications and volume popup are switched off while this one runs and come back when it
stops (`./noctalia.sh show` does it by hand).
On KDE, remove Plasma's own panel yourself. On Hyprland without uwsm, services do not start by themselves; add
`/path/to/baaaar/run.sh` to the programs it starts. Always start it with `run.sh`: without it the bar needs about twice the memory.

## Change it
Right-click any part of the bar for its options, or open Settings: presets, style, colour, layout (drag modules between
left, middle, right and off), size, motion, system. Sliders that unfold under the pointer are off, because they push the
neighbours aside; Settings > Motion switches them on.

The file is `~/.config/baaaar/config.json`. It holds only what you changed and is read again when you save it. All options
with their defaults are at the top of [core/logic.js](core/logic.js). A few are only in the file:

```json
{
  "bar": { "screens": ["eDP-1"] },
  "colors": { "cpu": "#4ade80" },
  "custom": {
    "kernel": { "icon": "memory", "exec": "uname -r", "every": 60, "click": "foot btop", "tip": "Kernel" }
  }
}
```

A module of your own appears under Layout as soon as it is in `custom`; drag it onto the bar. `icon` is a
[Material Symbols](https://fonts.google.com/icons) name, `exec` a command whose first line is shown every `every` seconds.

## Mouse
Click opens, right-click shows what can be done with it, the wheel changes it (volume, brightness, workspace), a middle
click does the quick thing (mute, pause, close).

## Keys and scripts
    B="qs ipc -p /path/to/baaaar/shell.qml call baaaar"
    $B toggle launcher          # home quick system weather clipboard capture wallpaper shelf companion claude session settings
    $B act record               # any button by name: lock dark night quiet awake focus region look pick record ...
    $B shelf ~/file.pdf         # puts a file (full path), a link or words on the shelf
    $B ask "What is on today?"  # asks the companion
    $B set look.palette '"nord"'
    $B set bar.center '["pill"] '    # a list needs the space at the end, or qs takes it apart

## Coding agents
Press Connect in the companion's card to watch and answer Claude Code, Codex, Gemini CLI and opencode. It adds a small hook to
their own settings (`~/.claude/settings.json`, `~/.codex/hooks.json` ...) and keeps a dated copy next to the file.
`python3 agents/hooks.py status | install | uninstall` does the same by hand. Agents that are already open have to be started again.

- If the bar is not running or you answer in the terminal, the terminal decides as always. Nothing is ever allowed by itself.
- A long command has to be opened in full before Allow appears, and buttons wait 0.9 s so that a stray click counts for nothing.
- The hook and its protocol come from Emba. Only one program can listen: if Emba runs, the bar leaves the agents to it.
  "Watches coding agents" in Settings > Layout > Companion switches this part off.
- On KDE it cannot bring an agent's terminal to the front.

## The companion's answers
By default they come from Claude Code with your own sign-in and count towards your plan. Settings > Layout > Companion has the
model, the effort, a local model instead (any server that speaks the OpenAI format) or none at all.
The model can read a file or a picture you hand to it, and search the web when you hand it nothing. For everything else it can
only ask the bar for things on a fixed list:
harmless ones (dark, quiet, timer, a to-do, a setting) happen at once and can be undone, all others wait for your click.
It cannot run commands, and cannot change commands in the settings.

## What leaves the computer
- **Companion**: only when you ask it something: your words, what you handed to it, what you told it to remember and, unless
  "Is told about the computer" is off, the time, weather, load, music, to-dos, reminders, layout and what your agents are doing.
  To Claude, or nowhere with a local model. Web searches go through Claude. What the hooks report stays on this computer.
- **Weather** sends the town to open-meteo.com. **Lyrics** send song names to lrclib.net. Both are off until you switch them on.
- **Updates**, if on the bar, ask your distribution's servers.

## Other systems
Quickshell does not run on Windows or macOS. The modules and panels only read from the files in `core/`,
so a port means replacing those and the window in `Bar.qml`.

`node test.mjs` checks the logic. [PLAN.md](PLAN.md) has the decisions and gotchas.
