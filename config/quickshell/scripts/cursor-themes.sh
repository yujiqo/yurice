#!/bin/sh
home_icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
user_dirs="$home_icons
$HOME/.icons"
system_dirs=$(printf '%s\n' "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr ':' '\n' | sed 's|/*$|/icons|')
system_dirs="$system_dirs
/usr/local/share/icons
/usr/share/icons"

scan() {
  scope="$1"
  printf '%s\n' "$2" | while IFS= read -r dir; do
    [ -n "$dir" ] && [ -d "$dir" ] || continue
    for theme in "$dir"/*/; do
      theme=${theme%/}
      [ -d "$theme/cursors" ] || continue
      id=${theme##*/}
      name=$(sed -n 's/^Name[[:space:]]*=[[:space:]]*//p' "$theme/index.theme" 2>/dev/null | head -n 1 | tr -d '\t\r')
      printf '%s\t%s\t%s\n' "$id" "${name:-$id}" "$scope"
    done
  done
}

{
  scan system "$system_dirs"
  scan user "$user_dirs"
} | awk -F '\t' '
  !($1 in scope) { order[++count] = $1; name[$1] = $2; scope[$1] = $3; next }
  $3 == "system" { scope[$1] = "system" }
  END { for (i = 1; i <= count; i++) printf "%s\t%s\t%s\n", order[i], name[order[i]], scope[order[i]] }
'
