#!/bin/sh
# Prints how many updates wait, and the first names.
if command -v checkupdates >/dev/null; then checkupdates 2>/dev/null | cut -d' ' -f1
elif command -v dnf >/dev/null; then dnf -q check-update 2>/dev/null | awk 'NF == 3 { print $1 }'
elif command -v apt >/dev/null; then apt list --upgradable 2>/dev/null | sed 1d | cut -d/ -f1
fi
