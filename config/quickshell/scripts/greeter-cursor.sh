#!/bin/sh
from="$1"
to="$2"
mkdir -p "$to" 2>/dev/null || exit 0
find "$to" -mindepth 1 -maxdepth 1 -type l -exec rm -f {} + 2>/dev/null
[ -d "$from" ] || exit 0
for theme in "$from"/*/; do
  theme=${theme%/}
  [ -d "$theme/cursors" ] && ln -sfn "$theme" "$to/${theme##*/}"
done
exit 0
