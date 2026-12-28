#!/bin/sh
# Prints the wallpaper's file, whoever set it. The first that answers wins.
# wallpaper.sh set <file> : changes it, with whatever draws it here.
try() { [ -f "$1" ] && printf '%s\n' "$1" && exit 0; }
has() { command -v "$1" >/dev/null 2>&1; }
if [ "$1" = set ]; then
    f=$2
    [ -f "$f" ] || exit 1
    if has noctalia && pgrep -x noctalia >/dev/null; then exec noctalia msg wallpaper-set "$f"; fi
    for d in awww swww; do has $d && $d query >/dev/null 2>&1 && exec $d img "$f"; done
    case "$XDG_CURRENT_DESKTOP" in
    *KDE*) exec plasma-apply-wallpaperimage "$f" ;;
    *GNOME*) gsettings set org.gnome.desktop.background picture-uri-dark "file://$f"; exec gsettings set org.gnome.desktop.background picture-uri "file://$f" ;;
    esac
    if pgrep -x hyprpaper >/dev/null; then hyprctl hyprpaper preload "$f"; exec hyprctl hyprpaper wallpaper ",$f"; fi
    has swaybg || exit 1
    pid=${XDG_RUNTIME_DIR:-/tmp}/baaaar-swaybg
    old=$(cat "$pid" 2>/dev/null)
    swaybg -m fill -i "$f" >/dev/null 2>&1 &
    echo "$! $f" > "$pid"
    sleep 0.4
    [ -n "$old" ] && [ "$(ps -o comm= -p "${old%% *}")" = swaybg ] && kill "${old%% *}"
    exit 0
fi
if has noctalia && pgrep -x noctalia >/dev/null; then try "$(noctalia msg wallpaper-get 2>/dev/null | head -1)"; fi
own=$(cat "${XDG_RUNTIME_DIR:-/tmp}/baaaar-swaybg" 2>/dev/null) && [ "$(ps -o comm= -p "${own%% *}")" = swaybg ] && try "${own#* }"
for d in awww swww; do has $d && try "$($d query 2>/dev/null | sed -n 's/.*image: //p' | head -1)"; done
has hyprctl && [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && try "$(hyprctl hyprpaper listactive 2>/dev/null | sed -n 's/^[^=]*= *//p' | head -1)"
case "$XDG_CURRENT_DESKTOP" in
*KDE*) try "$(sed -n 's|^Image=\(file://\)\{0,1\}||p' "${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null | tail -1)" ;;
*GNOME*) try "$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null | sed "s|^'file://||; s|'\$||")" ;;
esac
exit 1
