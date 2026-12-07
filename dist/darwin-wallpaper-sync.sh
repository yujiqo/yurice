state_dir="$HOME/.local/state/yurice"
state_file="$state_dir/darwin-wallpaper"

wall="$(/usr/bin/osascript -e 'tell application "System Events" to get picture of current desktop' 2>/dev/null || true)"

[ -n "$wall" ] && [ -f "$wall" ] || exit 0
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
