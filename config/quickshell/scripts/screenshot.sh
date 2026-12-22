#!/usr/bin/env bash
# screenshot.sh <image> <x> <y> <width> <height> <yes|no> [drawing]: crops, copies and optionally saves it
set -eu
png=${1%.ppm}.png
if [ -n "${7:-}" ]; then
  ffmpeg -v error -y -i "$1" -i "$7" -filter_complex "[0]crop=$4:$5:$2:$3,format=gbrp[a];[1]scale=$4:$5[b];[a][b]overlay=format=gbrp" -frames:v 1 "$png"
  rm -f "$7"
else
  ffmpeg -v error -y -i "$1" -vf "crop=$4:$5:$2:$3" -frames:v 1 "$png"
fi
wl-copy -t image/png < "$png" >/dev/null 2>&1
if [ "$6" = yes ]; then
  d="$(xdg-user-dir PICTURES)/Screenshots"; f="$d/$(date +%F_%H-%M-%S).png"
  mkdir -p "$d"; cp "$png" "$f"; echo "${f/#$HOME/\~}"
fi
