#!/bin/sh
wall="$1"; avatar="$2"; colors="$3"; size="$4"; cache="$5"; dir="$6"; clock="$7"; cursor="$8"; cursor_dir="$9"; crop="${10}"; shape="${11}"; motion="${12}"
key="$wall${crop:+|$crop}"
mkdir -p "$(dirname "$cache")"
if [ -f "$wall" ] && [ "$(cat "$cache.path" 2>/dev/null)" != "$key" ]; then
  if [ -n "$crop" ]; then
    magick "$wall[0]" -crop "$crop" +repage -resize "$size^" -strip -quality 95 "$cache.tmp.jpg" || exit 1
  else
    magick "$wall[0]" -resize "$size^" -strip -quality 95 "$cache.tmp.jpg" || exit 1
  fi
  mv "$cache.tmp.jpg" "$cache"
  printf %s "$key" > "$cache.path"
fi
[ -d "$dir" ] && [ -w "$dir" ] || exit 0
if [ -f "$wall" ] && [ -f "$cache" ]; then
  cp "$cache" "$dir/.wallpaper.tmp" && mv "$dir/.wallpaper.tmp" "$dir/wallpaper.jpg"
else
  rm -f "$dir/wallpaper.jpg"
fi
if [ -f "$avatar" ]; then
  magick "$avatar[0]" -resize "256x256^" -strip -quality 92 "$dir/.avatar.tmp.jpg" && mv "$dir/.avatar.tmp.jpg" "$dir/avatar.jpg"
else
  rm -f "$dir/avatar.jpg"
fi
[ -f "$colors" ] && cp "$colors" "$dir/.colors.tmp" && mv "$dir/.colors.tmp" "$dir/colors.json"
[ -n "$clock" ] && printf %s "$clock" > "$dir/.clock.tmp" && mv "$dir/.clock.tmp" "$dir/clock.json"
[ -n "$cursor" ] && printf %s "$cursor" > "$dir/.cursor.tmp" && mv "$dir/.cursor.tmp" "$dir/cursor.json"
[ -n "$shape" ] && printf %s "$shape" > "$dir/.shape.tmp" && mv "$dir/.shape.tmp" "$dir/shape.json"
[ -n "$motion" ] && printf %s "$motion" > "$dir/.motion.tmp" && mv "$dir/.motion.tmp" "$dir/motion.json"
if [ -n "$cursor_dir" ] && [ -d "$cursor_dir/cursors" ]; then
  stamp="$cursor_dir $(stat -Lc %Y "$cursor_dir" 2>/dev/null)"
  if [ "$(cat "$dir/icons/.source" 2>/dev/null)" != "$stamp" ]; then
    rm -rf "$dir/icons"
    mkdir -p "$dir/icons/${cursor_dir##*/}" && cp -a "$cursor_dir/." "$dir/icons/${cursor_dir##*/}/" && printf %s "$stamp" > "$dir/icons/.source"
    chmod -R u+w,a+rX "$dir/icons" 2>/dev/null
  fi
else
  rm -rf "$dir/icons"
fi
chmod 644 "$dir"/wallpaper.jpg "$dir"/avatar.jpg "$dir"/colors.json "$dir"/clock.json "$dir"/cursor.json "$dir"/shape.json "$dir"/motion.json 2>/dev/null
exit 0
