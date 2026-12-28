#!/bin/sh
# noctalia.sh hide|show : while this bar runs, Noctalia's bar, notifications and volume popup step aside. Does nothing without Noctalia.
# What was on before is written down, so that `show` puts back exactly that.
command -v noctalia >/dev/null || exit 0
kept=${XDG_STATE_HOME:-$HOME/.local/state}/baaaar/noctalia
if [ "$1" = show ]; then
    noctalia msg bar-show
    [ -f "$kept" ] || exit 0
    left=
    while read -r key; do noctalia msg config-set "$key" true >/dev/null || left="$left$key
"; done < "$kept"
    # Noctalia may be gone already (log-out); then the next `show` does it.
    if [ -n "$left" ]; then printf %s "$left" > "$kept"; else rm "$kept"; fi
    exit 0
fi
# At login Noctalia may still be starting.
for _ in 1 2 3 4 5 6 7 8 9 10; do
    noctalia msg bar-hide >/dev/null 2>&1 && break
    pgrep -x noctalia >/dev/null || [ "$_" -lt 5 ] || exit 0
    sleep 1
done
mkdir -p "${kept%/*}"
keys="osd.enabled notification.enable_daemon"
grep -q '"notifications": *"off"' "${XDG_CONFIG_HOME:-$HOME/.config}/baaaar/config.json" 2>/dev/null && keys=osd.enabled
for key in $keys; do
    [ "$(noctalia msg config-get $key 2>/dev/null | sed 's/.*= *//')" = true ] || continue
    grep -qx "$key" "$kept" 2>/dev/null || echo "$key" >> "$kept"
    noctalia msg config-set $key false >/dev/null
done
