#!/bin/sh
cache="$1"
shift
target=48
mkdir -p "$cache" || exit 1

word() {
  od -An -t u4 -j "$2" -N 4 "$1" | tr -d ' '
}

sample() {
  for name in left_ptr default; do
    [ -f "$1/$name" ] && { printf '%s\n' "$1/$name"; return; }
  done
  for file in "$1"/*; do
    [ -f "$file" ] && { printf '%s\n' "$file"; return; }
  done
}

render() {
  file="$1"
  out="$2"
  [ "$(head -c 4 "$file" 2>/dev/null)" = Xcur ] || return 1
  header=$(word "$file" 4)
  count=$(word "$file" 12)
  [ "${count:-0}" -gt 0 ] && [ "$count" -le 256 ] || return 1
  position=$(od -An -t u4 -j "$header" -N $((count * 12)) "$file" | tr -s ' ' '\n' | grep -v '^$' |
    awk -v target="$target" '
      NR % 3 == 1 { type = $1 }
      NR % 3 == 2 { size = $1 }
      NR % 3 == 0 && type == 4294770690 {
        distance = size > target ? size - target : target - size
        if (best == "" || distance < best) { best = distance; position = $1 }
      }
      END { print position }
    ')
  [ -n "$position" ] || return 1
  width=$(word "$file" $((position + 16)))
  height=$(word "$file" $((position + 20)))
  [ "${width:-0}" -gt 0 ] && [ "$width" -le 512 ] && [ "${height:-0}" -gt 0 ] && [ "$height" -le 512 ] || return 1
  tail -c +$((position + 37)) "$file" | head -c $((width * height * 4)) |
    magick -size "${width}x${height}" -depth 8 BGRA:- -channel RGB -fx 'a > 0 ? min(1, u / a) : 0' +channel -trim +repage "$out.tmp.png" &&
    mv "$out.tmp.png" "$out"
}

keep=""
for theme in "$@"; do
  [ -d "$theme/cursors" ] || continue
  id=${theme##*/}
  out="$cache/$id.png"
  keep="$keep
$id.png"
  file=$(sample "$theme/cursors")
  [ -n "$file" ] || continue
  [ -f "$out" ] && [ "$out" -nt "$theme" ] && [ "$out" -nt "$file" ] && continue
  render "$file" "$out" || rm -f "$out" "$out.tmp.png"
done

for png in "$cache"/*.png; do
  [ -f "$png" ] || continue
  printf '%s\n' "$keep" | grep -qxF "${png##*/}" || rm -f "$png"
done
exit 0
