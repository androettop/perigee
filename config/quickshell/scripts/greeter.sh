#!/usr/bin/env bash
# greeter.sh <wallpaper>...: copies the theme and the first existing wallpaper for the login screen, if installed.
# Only the settings it needs are copied, since another user reads them.
set -eu
target=/var/lib/perigee state=.local/state/perigee
[ -w "$target" ] || exit 0
mkdir -p "$target/$state"
[ ! -e "$HOME/$state/theme.json" ] || jq '.customWallpapers = []' "$HOME/$state/theme.json" > "$target/$state/theme.json"
[ ! -e "$HOME/$state/settings.json" ] ||
  jq '{language, clocks, keyboard, sensitivity, naturalScroll, animations, monitors}' "$HOME/$state/settings.json" > "$target/$state/settings.json"
for f; do
  [ -s "$f" ] || continue
  cmp -s "$f" "$target/wallpaper" || { cp "$f" "$target/wallpaper.new"; mv "$target/wallpaper.new" "$target/wallpaper"; }
  break
done
chmod -R a+rX "$target"
