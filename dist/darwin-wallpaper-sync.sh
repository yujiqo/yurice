state_dir="$HOME/.local/state/yurice"
state_file="$state_dir/darwin-wallpaper"

wall="$(/usr/bin/osascript -e 'tell application "System Events" to get picture of current desktop' 2>/dev/null || true)"

[ -n "$wall" ] && [ -f "$wall" ] || exit 0

case "$wall" in
  "$HOME/Library/Containers/"*)
    library_copy="$HOME/Pictures/Wallpapers/$(basename "$wall")"
    if [ ! -f "$library_copy" ]; then
      echo "yurice-sync: $wall is in a sandboxed cache macOS won't let us read, and $library_copy doesn't exist" >&2
      exit 0
    fi
    wall="$library_copy"
    ;;
esac
case "$(printf '%s' "$wall" | tr '[:upper:]' '[:lower:]')" in
  *.jpg | *.jpeg | *.png | *.webp | *.heic) ;;
  *) exit 0 ;;
esac

mkdir -p "$state_dir"
if [ "${1:-}" != "--force" ] && [ "$(cat "$state_file" 2>/dev/null)" = "$wall" ]; then
  exit 0
fi

matugen image "$wall" -c "$matugen_config" --source-color-index 0 -q
printf '%s' "$wall" > "$state_file"
