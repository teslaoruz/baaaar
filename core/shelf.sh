#!/bin/sh
# shelf.sh look <paths…>      one line each: bytes, "dir", "file" or "gone", kind of file
#          keep <dir> <paths…> copies them into <dir>, prints where to
#          fetch <dir> <url>   downloads it into <dir>, prints where to
#          paste <dir>         what is on the clipboard: "file <path>" for each, or "words"
#          copy <urls…>        puts files on the clipboard, for a file manager to paste
what=$1; shift
free() { # a name in $1 that is not taken yet, like $2
    n=${2##*/}; f=$1/$n; i=2
    while [ -e "$f" ]; do case "$n" in ?*.*) f="$1/${n%.*} $i.${n##*.}" ;; *) f="$1/$n $i" ;; esac; i=$((i + 1)); done
    printf '%s\n' "$f"
}
case "$what" in
look) for p; do
    if [ -d "$p" ]; then printf '0\tdir\tinode/directory\n'
    elif [ -e "$p" ]; then printf '%s\tfile\t%s\n' "$(stat -Lc %s -- "$p")" "$(file -Lb --mime-type -- "$p")"
    else printf '0\tgone\t\n'; fi
done ;;
keep) dir=$1; shift; mkdir -p "$dir"; for p; do f=$(free "$dir" "$p"); cp -r --reflink=auto -- "$p" "$f" && printf '%s\n' "$f"; done ;;
fetch) mkdir -p "$1"; n=${2%%[?#]*}; f=$(free "$1" "${n##*/}"); curl -fsSL -m 60 --proto =http,https --max-filesize 100000000 -o "$f" -- "$2" && printf '%s\n' "$f" ;;
paste) types=$(wl-paste --list-types 2>/dev/null)
    case "$types" in
    *text/uri-list*) wl-paste -n -t text/uri-list | tr -d '\r' | grep '^file://' | sed 's/^/file /' ;;
    *text/plain*) echo words ;;
    *image/png*) mkdir -p "$1"; f=$(free "$1" "Picture $(date '+%Y-%m-%d %H-%M-%S').png"); wl-paste -t image/png > "$f" && printf 'file %s\n' "$f" ;;
    esac ;;
copy) for u; do printf '%s\r\n' "$u"; done | wl-copy -t text/uri-list ;;
esac
