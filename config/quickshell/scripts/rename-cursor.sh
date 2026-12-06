#!/bin/sh
from="$1"
name="$2"
[ -d "$from/cursors" ] && [ -n "$name" ] || exit 2
to="$(dirname "$from")/$name"
[ -e "$to" ] && exit 3
mv -- "$from" "$to" || exit 2

index="$to/index.theme"
if [ -f "$index" ] && grep -q '^[[:space:]]*Name[[:space:]]*=' "$index"; then
  awk -v name="$name" '!done && /^[[:space:]]*Name[[:space:]]*=/ { print "Name=" name; done = 1; next } { print }' "$index" >"$index.tmp"
elif [ -f "$index" ] && grep -q '^[[:space:]]*\[Icon Theme\]' "$index"; then
  awk -v name="$name" '{ print } !done && /^[[:space:]]*\[Icon Theme\]/ { print "Name=" name; done = 1 }' "$index" >"$index.tmp"
elif [ -f "$index" ]; then
  { cat "$index"; printf '\n[Icon Theme]\nName=%s\n' "$name"; } >"$index.tmp"
else
  printf '[Icon Theme]\nName=%s\n' "$name" >"$index.tmp"
fi
mv "$index.tmp" "$index"
touch "$to"
exit 0
