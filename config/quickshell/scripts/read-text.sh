#!/usr/bin/env bash
# read-text.sh <image> <x> <y> <width> <height>: copies the text in that part and prints it in one line
set -eu
languages=$(tesseract --list-langs | tail -n +2 | grep -vx osd | paste -sd+)
# Bigger, as screens have fewer dots than the scans it expects
text=$(ffmpeg -v error -i "$1" -vf "crop=$4:$5:$2:$3,scale=iw*3:-1:flags=lanczos,format=gray" -frames:v 1 -f image2pipe -c:v png - |
  tesseract - - -l "$languages" --psm 6 2>/dev/null | sed 's/[[:space:]]*$//')
[ -n "${text//[[:space:]]/}" ] || exit 0
wl-copy -- "$text" >/dev/null 2>&1
tr -s '[:space:]' ' ' <<< "$text"
