#!/usr/bin/env bash
# screenshot.sh <image> <x> <y> <width> <height> <yes|no>: crops, copies and optionally saves it
set -eu
png=${1%.ppm}.png
ffmpeg -v error -y -i "$1" -vf "crop=$4:$5:$2:$3" -frames:v 1 "$png"
wl-copy -t image/png < "$png" >/dev/null 2>&1
if [ "$6" = yes ]; then
  d="$(xdg-user-dir PICTURES)/Screenshots"; f="$d/$(date +%F_%H-%M-%S).png"
  mkdir -p "$d"; cp "$png" "$f"; echo "${f/#$HOME/\~}"
fi
