#!/bin/sh
# clip.sh text|image/png : run by `wl-paste --type … --watch` for everything that is copied, which comes in on stdin.
# Prints one line for each: "text %41%42" or "image <file>".
if [ "$1" = text ]; then data=$(head -c 100000 | od -An -v -tx1 | tr -d ' \n' | sed 's/../%&/g'); cat > /dev/null
else
    dir=${XDG_RUNTIME_DIR:?}/baaaar-clips
    mkdir -p -m 700 "$dir"
    data=$dir/$(date +%s%N).png
    cat > "$data"
fi
types=$(wl-paste --list-types 2>/dev/null)
drop() { [ "$1" = text ] || rm -f "$data"; exit 0; }
case "$CLIPBOARD_STATE" in sensitive | nil | clear) drop "$1" ;; esac
case "$types" in *passwordManagerHint*) drop "$1" ;; esac       # password managers mark what nobody should keep
case "$types" in *text/plain* | *STRING*) plain=1 ;; *) plain= ;; esac
# A picture from a browser also comes as HTML, a cell from a spreadsheet also as a picture: plain words decide.
if [ "$1" = text ]; then [ -n "$plain" ] && [ -n "$data" ] && echo "text $data"
elif [ -n "$plain" ]; then drop image
else echo "image $data"
fi
exit 0
