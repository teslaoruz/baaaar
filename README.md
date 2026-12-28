<div align="center">

<img src="assets/logo.svg" width="112" alt="A sheep looking over a bar">

# baaaar

**A desktop bar you can change completely, with a sheep looking over it.**

Windows (early version) and Linux (niri, Hyprland, KDE Plasma)

[Install](#install) · [What it does](#what-it-does) · [Change it](#change-it) · [Commands](#commands) · [Privacy](#what-leaves-your-computer) · [Problems](#when-something-is-wrong)

<img src="docs/launcher-dark.png" width="820" alt="The bar on Windows with its start menu open, in the dark theme">

</div>

## Install

| System | |
|---|---|
| **Windows 11** | [Installer](#windows). Early version, see what is [not there yet](#not-on-windows-yet). |
| **Linux** | [From this repository](#linux), on niri, Hyprland or KDE Plasma |
| **macOS** | Not yet |

### Windows

1. Download [**baaaar-setup.exe**](https://github.com/teslaoruz/baaaar/releases/latest/download/baaaar-setup.exe) and open it. It needs no administrator rights.
2. Windows may say that it protected your PC, because the installer is not signed. If you want to go on, choose
   **More info**, then **Run anyway**. The checksum is on the [release page](https://github.com/teslaoruz/baaaar/releases).
3. The bar appears above the Windows taskbar and starts with Windows, if you leave that ticked.

**Update:** run the newer installer over it. **Remove:** Windows Settings > Apps > Installed apps > baaaar. Your own settings
stay in `%APPDATA%\baaaar`; delete that folder too if you do not want them any more. **Stop it for now:** right-click the sheep near the clock of the
Windows taskbar, then Quit.

Every change to this repository installs, uses and removes it on a fresh Windows Server 2025, which has the desktop of Windows 11. It has not been tried on
Windows 10 or with several screens.

### Linux

You need [Quickshell](https://quickshell.org) 0.3 or newer, Python 3 and the font Material Symbols Rounded. On Arch Linux:

```sh
sudo pacman -S --needed quickshell python ttf-material-symbols-variable git
git clone https://github.com/teslaoruz/baaaar ~/.local/share/baaaar-app
~/.local/share/baaaar-app/install.sh
```

On other distributions, [install Quickshell](https://quickshell.org/docs/v0.3.2/guide/install-setup/) and the
[font](https://github.com/google/material-design-icons/tree/master/variablefont) first, then run the last two lines. Only Arch has been tried.

- **niri:** nothing else to do. This is where it is used every day.
- **Hyprland:** without uwsm, services do not start by themselves. Add `~/.local/share/baaaar-app/run.sh` to the programs Hyprland
  starts. Tried in a nested session only.
- **KDE Plasma:** remove Plasma's own panel yourself. Install `python-gobject`. Tried with KDE's window manager in a virtual screen, not in a
  full Plasma session.

**Update:** `git -C ~/.local/share/baaaar-app pull`, then `systemctl --user restart baaaar`.
**Remove:** `~/.local/share/baaaar-app/uninstall.sh`, then delete the folder. Your settings stay in `~/.config/baaaar`.

<details>
<summary>Optional programs, each for one part of the bar</summary>

| For | Install |
|---|---|
| Network, Bluetooth, power profiles | NetworkManager, BlueZ, power-profiles-daemon |
| Clipboard and shelf | `wl-clipboard` |
| Screenshots, drawing on them, copying text from them | `grim` and `slurp`, `swappy` or `satty`, `tesseract` with a language |
| Screen recording | `wf-recorder` or `gpu-screen-recorder` |
| Colour picker | `hyprpicker` |
| Night light | `wlsunset`, `hyprsunset` or `gammastep` |
| Sound wave | `cava` |
| The sheep's answers | [Claude Code](https://claude.com/claude-code), or a local model |

What is missing is left out or says so. If Noctalia is installed, its bar, notifications and volume popup are switched off while baaaar runs and come back when it stops.

</details>

## What it does

<img src="docs/bar.png" width="820" alt="The bar: start button, apps, network and sound, clock, and the sheep">

- **Bar:** start button, workspaces, apps, network, sound, brightness, battery, processor, memory, weather, clock and many more. Drag the
  parts where you want them. What you rarely need waits behind an arrow.
- **Start menu:** search apps, windows and actions, do sums, `:` for emoji, `>` for a command.
- **Panels:** quick settings, system load, calendar with timer and to-dos, clipboard, screenshots, wallpapers.
- **Shelf:** drop files, pictures or links on the bar and drag them out again somewhere else.
- **The sheep** answers questions, sets reminders and changes the bar for you. It also watches your coding agents (Claude Code, Codex, Gemini CLI,
  opencode): an **orange dot** means one needs you, a **green dot** means one is done. (Linux only for now.)

<table>
<tr>
<td valign="top"><img src="docs/home.png" alt="The home panel with clock, timer, to-dos and calendar"></td>
<td valign="top"><img src="docs/quick.png" alt="Quick settings"></td>
<td valign="top"><img src="docs/system.png" alt="Processor, memory, network and disks"></td>
</tr>
</table>

### Not on Windows yet

The sheep is there, but it cannot answer questions or watch coding agents. Also missing: music controls, clipboard history, screenshots, colour picker, night light, Bluetooth, virtual desktops and choosing another speaker. Windows does not let a bar show other apps' tray icons, so the Windows taskbar stays below it.

## Change it

Right-click any part of the bar, or open **Settings**: presets, style, colours, layout, size, motion.

<img src="docs/settings.png" width="640" alt="The settings window with its presets">

Everything is also in one file, `~/.config/baaaar/config.json` (Windows: `%APPDATA%\baaaar\config.json`). It holds only what
you changed, and the bar follows it as soon as you save. All options are at the top of [core/logic.js](core/logic.js). For example:

```json
{
  "look": { "palette": "nord", "theme": "dark" },
  "bar": { "edge": "top", "height": 40 },
  "mod": { "companion": { "name": "Dolly", "mark": "sheep" } }
}
```

On Linux you can add a part of your own. It appears under Settings > Layout, ready to be dragged onto the bar:

```json
{
  "custom": {
    "kernel": { "icon": "memory", "exec": "uname -r", "every": 60, "click": "foot btop", "tip": "Kernel" }
  }
}
```

`icon` is a [Material Symbols](https://fonts.google.com/icons) name, and `exec` a command whose first line is shown.

**Mouse:** click opens, right-click shows options, the wheel changes (volume, brightness, workspace), middle click does the quick thing (mute, pause, close).

## Commands

For keyboard shortcuts and scripts. On Linux the command is `~/.local/bin/baaaar`, on Windows `%LOCALAPPDATA%\Programs\baaaar\baaaar.exe`.

```sh
baaaar toggle launcher            # home quick system weather clipboard capture wallpaper shelf companion session settings
baaaar act dark                   # any button by its name: lock night quiet awake focus ...
baaaar ask "What is on today?"    # asks the sheep
baaaar shelf ~/file.pdf           # puts a file, a link or words on the shelf
baaaar set look.palette '"nord"'  # changes a setting
```

## The sheep and your coding agents

Linux only for now.

- **Answers** come from Claude Code with your own sign-in and count towards your plan. Settings > Layout > Companion has a local model instead, or none.
  It cannot run commands. Anything that is not harmless waits for your click.
- **Agents:** press **Connect** in its card. That adds a small hook to the settings of your agents and keeps a dated copy of them.
  Restart agents that are already open. `python3 agents/hooks.py uninstall` takes the hooks out again.
- Nothing is ever allowed by itself. If the bar is not running, or you answer in the terminal, the terminal decides as always.
- You would rather have no sheep? Settings > Layout > Companion > Mark has a ring, a dot and bars, or drag it off the bar.

## What leaves your computer

- **The sheep**, only when you ask it something: your words, what you handed to it or told it to remember, and a few facts about the computer
  such as time, load and to-dos (Settings: "Is told about the computer"). They go to Claude, or nowhere with a local model.
- **Weather** sends your town to open-meteo.com and **lyrics** send song names to lrclib.net. Both are off until you switch them on.
- **Updates** (Linux), if you put it on the bar, asks your distribution's servers.

Nothing else. There is no telemetry.

## When something is wrong

| What you see | What to do |
|---|---|
| Words such as `wifi` instead of icons (Linux) | Install the font Material Symbols Rounded, then restart the bar |
| No bar (Linux) | `journalctl --user -u baaaar -n 50` says why |
| No bar (Windows) | Start baaaar from the Start menu, then look at `%TEMP%\baaaar-log.txt` |
| You changed something and want to go back | Rename `config.json`; the bar starts again with its defaults |
| The bar uses a lot of memory (Linux) | Start it with `run.sh` or the service, not with `qs` directly |

Something else? [Open an issue](https://github.com/teslaoruz/baaaar/issues) with your system and what the log says.

## Working on it

`node test.mjs` checks the logic and `python windows/test_host.py` the Windows part. [PLAN.md](PLAN.md) has the decisions and what was hard to
find out. `windows\start.cmd` runs the bar from the source on Windows.

## Thanks to

- [Smooth](https://github.com/fursonek/smooth), a bar for Windows that inspired this one. Two small functions in `core/logic.js`, `spring` and `accent`, are adapted
  from its MIT-licensed parts ([notice](licenses/smooth-MIT.txt)).
- [Emba](https://github.com/teslaoruz/emba), where the hook for coding agents comes from.
- [Quickshell](https://quickshell.org) and [Qt](https://www.qt.io) (LGPL-3.0), which it is built on.
- [Material Symbols](https://github.com/google/material-design-icons) (Apache-2.0), [Unicode](https://www.unicode.org) for the emoji names,
  [Open-Meteo](https://open-meteo.com) and [LRCLIB](https://lrclib.net).
- The palettes Catppuccin, Gruvbox, Nord, Rosé Pine, Tokyo Night, Everforest and Dracula.

## Licence

[GPL-3.0](LICENSE): use it, change it, share it. Versions you share stay open under the same licence. Parts by others are in [licenses](licenses).
