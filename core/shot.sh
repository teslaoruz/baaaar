#!/bin/sh
# shot.sh look <file> : a part of the screen, or all of it with a click, into that file and nowhere else.
# shot.sh region|screen|window|edit|words <folder> <screen> : takes a picture, copies it, prints its file (or the words in it).
exec < /dev/null                 # slurp would wait for the end of what comes in
kind=$1 dir=$2
if [ "$kind" = look ]; then
    mkdir -p "${dir%/*}" || exit 1
    case "$XDG_CURRENT_DESKTOP" in
    *KDE*) rm -f "$dir"; spectacle -b -n -r -o "$dir" || exit 1 ;;
    *) area=$(slurp -o -d) || exit 0; sleep 0.15; grim -g "$area" "$dir" || exit 1 ;;
    esac
    [ -s "$dir" ] && printf 'file %s\n' "$dir"
    exit 0
fi
case "$dir" in "~"*) dir=$HOME${dir#\~} ;; "") dir=$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots ;; esac
mkdir -p "$dir" || exit 1
f=$dir/$(date +'Screenshot %Y-%m-%d %H-%M-%S').png
has() { command -v "$1" >/dev/null 2>&1; }
[ "$kind" = words ] && f=$(mktemp --suffix=.png) && trap 'rm -f "$f"' EXIT
case "$XDG_CURRENT_DESKTOP" in
*KDE*)
    case $kind in screen) how=-m ;; window) how=-a ;; *) how=-r ;; esac
    spectacle -b -n $how -o "$f" || exit 1 ;;
*)
    case $kind in
    screen) grim -o "$3" "$f" || exit 1 ;;
    window)
        case "$XDG_CURRENT_DESKTOP" in
        *niri*) niri msg action screenshot-window --path "$f" && sleep 0.4 ;;
        *) at=$(hyprctl activewindow | sed -n 's/^[[:space:]]*at: //p') size=$(hyprctl activewindow | sed -n 's/^[[:space:]]*size: //p')
            grim -g "$at ${size%,*}x${size#*,}" "$f" || exit 1 ;;
        esac ;;
    *) area=$(slurp -d) || exit 0; grim -g "$area" "$f" || exit 1 ;;
    esac ;;
esac
[ -s "$f" ] || exit 0
case $kind in
words)
    langs=$(tesseract --list-langs 2>/dev/null | sed 1d | grep -v osd | paste -sd+)
    text=$(tesseract "$f" - -l "${langs:-eng}" 2>/dev/null)
    [ -n "$text" ] && printf '%s' "$text" | wl-copy
    printf 'words %s\n' "$(printf '%s' "$text" | tr '\n' ' ' | cut -c1-200)"
    exit 0 ;;
edit) if has satty; then satty -f "$f" -o "$f"; elif has swappy; then swappy -f "$f" -o "$f"; fi ;;
esac
wl-copy -t image/png < "$f"
printf 'file %s\n' "$f"
