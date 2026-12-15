#!/bin/sh
dir="$HOME/.cache/yurice"
target="$dir/kitty-colors-next.conf"
shown="$dir/kitty-colors.conf"
current="$dir/kitty-fade.current"
token="$dir/kitty-fade.token"
frames="$dir/kitty-fade-$$.frames"
steps=36

printf %s $$ > "$token"
[ -f "$shown" ] || cp "$target" "$shown"
from="$shown"
[ -f "$current" ] && from="$current"

ttys=$(ps -A -o ppid= -o tty= | awk -v kitties="$(pgrep kitty)" '
  BEGIN { split(kitties, list); for (i in list) kitty[list[i]] = 1 }
  ($1 in kitty) && $2 !~ /^\?/ { print "/dev/" $2 }
')

awk -v n="$steps" '
  function hex(c, o) { return (index("0123456789abcdef", tolower(substr(c, o, 1))) - 1) * 16 + index("0123456789abcdef", tolower(substr(c, o + 1, 1))) - 1 }
  function color(s) { return s ~ /^#[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$/ }
  function key(name) {
    if (name ~ /^color[0-9]+$/) return substr(name, 6)
    if (name ~ /^(foreground|background|selection_foreground|selection_background|cursor)$/) return name
    return ""
  }
  FILENAME == ARGV[1] && /=/ {
    count = split($0, pairs, ";")
    for (i = 1; i <= count; i++) { split(pairs[i], kv, "="); if (color(kv[2])) old[kv[1]] = kv[2] }
    next
  }
  FILENAME == ARGV[1] { if (key($1) != "" && color($2)) old[key($1)] = $2; next }
  key($1) != "" && color($2) && (key($1) in old) { keys[++total] = key($1); new[key($1)] = $2 }
  END {
    for (step = 1; step <= n; step++) {
      p = step / n
      t = p < 0.5 ? 4 * p * p * p : 1 - (2 - 2 * p) ^ 3 / 2
      line = ""
      for (k = 1; k <= total; k++) {
        name = keys[k]
        line = line (k > 1 ? ";" : "") name "=#"
        for (o = 2; o <= 6; o += 2) { a = hex(old[name], o); b = hex(new[name], o); line = line sprintf("%02x", int(a + (b - a) * t + 0.5)) }
      }
      print line
    }
  }
' "$from" "$target" > "$frames"

while IFS= read -r frame; do
  read -r owner < "$token"
  [ "$owner" = $$ ] || { rm -f "$frames"; exit 0; }
  background=${frame#*background=}
  background=${background%%;*}
  for tty in $ttys; do printf '\033]21;%s\007\033]11;%s\007' "$frame" "$background" 2>/dev/null > "$tty"; done
  printf '%s\n' "$frame" > "$current"
  sleep 0.01
done < "$frames"
rm -f "$frames"

read -r owner < "$token"
[ "$owner" = $$ ] || exit 0
cp "$target" "$shown"
for pid in $(pgrep kitty); do kill -USR1 "$pid"; done
rm -f "$current"
