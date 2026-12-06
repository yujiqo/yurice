#!/bin/sh
source="$1"
dest="$2"
[ -n "$source" ] && [ -e "$source" ] && [ -n "$dest" ] || exit 2
work=$(mktemp -d) || exit 2
trap 'chmod -R u+rwX "$work" 2>/dev/null; rm -rf "$work"' EXIT

if [ -d "$source" ]; then
  root=$source
else
  root=$work/unpacked
  mkdir -p "$root" || exit 2
  case $source in
    *.zip | *.ZIP) unzip -q "$source" -d "$root" ;;
    *) tar -xf "$source" -C "$root" ;;
  esac >/dev/null 2>&1 || exit 2
fi

mkdir -p "$dest" || exit 2
find "$root" -maxdepth 4 -type d -name cursors >"$work/found" 2>/dev/null
tab=$(printf '\t')
installed=0
while IFS= read -r cursors; do
  [ -n "$(ls -A "$cursors" 2>/dev/null)" ] || continue
  theme=${cursors%/cursors}
  name=${theme##*/}
  if [ "$theme" = "$root" ] && [ "$root" = "$work/unpacked" ]; then
    name=$(basename "$source" | sed -E 's/\.(tar\.[A-Za-z0-9]+|tgz|txz|zip)$//')
  fi
  case $name in
    '' | . | .. | *'"'* | *\\* | *"$tab"* | ' '* | *' ') continue ;;
  esac
  if [ "$theme" != "$dest/$name" ]; then
    rm -rf "${dest:?}/$name"
    mkdir -p "$dest/$name" && cp -a "$theme/." "$dest/$name/" || exit 2
    chmod -R u+rwX "$dest/$name"
    touch "$dest/$name"
  fi
  printf '%s\n' "$name"
  installed=1
done <"$work/found"

[ "$installed" = 1 ] || exit 3
