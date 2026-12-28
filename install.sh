#!/bin/sh
# Starts the bar with every graphical session, as the user service "baaaar". Undo with ./uninstall.sh.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
command -v qs >/dev/null || command -v quickshell >/dev/null || { echo "Quickshell is missing: https://quickshell.org (Arch: pacman -S quickshell)"; exit 1; }
fc-list | grep -q 'Material Symbols Rounded' || echo "Note: icons need the font Material Symbols Rounded (Arch: ttf-material-symbols-variable)"
units=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
mkdir -p "$units"
cat > "$units/baaaar.service" <<U
[Unit]
Description=baaaar, a desktop bar
PartOf=graphical-session.target
After=graphical-session.target
ConditionEnvironment=WAYLAND_DISPLAY

[Service]
ExecStart=/bin/sh "$here/run.sh"
ExecStartPost=-/bin/sh "$here/noctalia.sh" hide
ExecStopPost=-/bin/sh "$here/noctalia.sh" show
# Programs started from the bar must outlive it.
KillMode=process
Restart=on-failure

[Install]
WantedBy=graphical-session.target
U
mkdir -p "$HOME/.local/bin"
ln -sf "$here/run.sh" "$HOME/.local/bin/baaaar"      # for commands like: baaaar toggle home
systemctl --user daemon-reload
systemctl --user enable baaaar.service
systemctl --user restart baaaar.service
echo "The bar is running. Settings: right-click it, or edit ${XDG_CONFIG_HOME:-$HOME/.config}/baaaar/config.json"
