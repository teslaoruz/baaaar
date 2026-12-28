#!/bin/sh
# Starts the bar with what must be set before it runs. Without this it needs about twice the memory.
# With words after it, it is a command for the bar that runs: run.sh toggle home. shell.qml has them all.
here=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
qs=$(command -v qs || command -v quickshell)
[ $# -gt 0 ] && exec "$qs" ipc -p "$here/shell.qml" call baaaar "$@"
# The allocator: no 2 MB blocks, few pools, and what is free goes back soon.
export MALLOC_CONF="${MALLOC_CONF:-thp:never,background_thread:true,narenas:1,dirty_decay_ms:0,muzzy_decay_ms:0}"
# Where another graphics card than NVIDIA draws the desktop, shell.qml uses Mesa alone, or NVIDIA's driver is loaded for nothing.
[ -f /usr/share/glvnd/egl_vendor.d/50_mesa.json ] && for card in /sys/class/drm/card[0-9]; do
    [ "$(cat "$card/device/boot_vga" 2>/dev/null)" = 1 ] && [ "$(basename "$(readlink -f "$card/device/driver")")" != nvidia ] && export BAAAAR_MESA=1
done
# The icon set can only be chosen before the start.
set=$(sed -n 's/^ *"appIcons": *"\([A-Za-z0-9 ._-]*\)".*/\1/p' "${BAAAAR_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/baaaar}/config.json" 2>/dev/null | head -1)
[ -n "$set" ] && export QS_ICON_THEME="$set"
exec "$qs" -n -p "$here/shell.qml"
