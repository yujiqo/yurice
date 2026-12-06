#!/bin/sh
home_icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
user_dirs="$home_icons
$HOME/.icons"
system_dirs=$(printf '%s\n' "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr ':' '\n' | sed 's|/*$|/icons|')
system_dirs="$system_dirs
/usr/local/share/icons
/usr/share/icons"

sample() {
  for name in left_ptr default; do
    [ -f "$1/$name" ] && { printf '%s\n' "$1/$name"; return; }
  done
  for file in "$1"/*; do
    [ -f "$file" ] && { printf '%s\n' "$file"; return; }
  done
}

sizes() {
  file=$(sample "$1/cursors")
  [ -n "$file" ] && [ "$(head -c 4 "$file" 2>/dev/null)" = Xcur ] || return
  header=$(od -An -t u4 -j 4 -N 4 "$file" | tr -d ' ')
  count=$(od -An -t u4 -j 12 -N 4 "$file" | tr -d ' ')
  [ "${count:-0}" -gt 0 ] && [ "$count" -le 256 ] || return
  od -An -t u4 -j "$header" -N $((count * 12)) "$file" | tr -s ' ' '\n' | grep -v '^$' |
    awk 'NR % 3 == 1 { type = $1 } NR % 3 == 2 && type == 4294770690 { print $1 }' |
    sort -n | uniq | paste -sd, -
}

scan() {
  scope="$1"
  printf '%s\n' "$2" | while IFS= read -r dir; do
    [ -n "$dir" ] && [ -d "$dir" ] || continue
    for theme in "$dir"/*/; do
      theme=${theme%/}
      [ -d "$theme/cursors" ] || continue
      id=${theme##*/}
      name=$(sed -n 's/^[[:space:]]*Name[[:space:]]*=[[:space:]]*//p' "$theme/index.theme" 2>/dev/null | head -n 1 | tr -d '\t\r')
      printf '%s\t%s\t%s\t%s\t%s\n' "$id" "${name:-$id}" "$scope" "$(sizes "$theme")" "$theme"
    done
  done
}

{
  scan user "$user_dirs"
  scan system "$system_dirs"
} | awk -F '\t' '
  !($1 in line) { order[++count] = $1; line[$1] = $0; scope[$1] = $3; next }
  $3 == "system" { scope[$1] = "system" }
  END {
    for (i = 1; i <= count; i++) {
      split(line[order[i]], field, "\t")
      printf "%s\t%s\t%s\t%s\t%s\n", field[1], field[2], scope[order[i]], field[4], field[5]
    }
  }
'
