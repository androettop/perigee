#!/usr/bin/env bash
# record.sh <no|system|microphone> <-g geometry | -o screen>: records until SIGINT, then prints the file
set -eu
audio=()
case $1 in
  system)     audio=("--audio=$(pactl get-default-sink).monitor") ;;
  microphone) audio=("--audio=$(pactl get-default-source)") ;;
esac
shift
d="$(xdg-user-dir VIDEOS)/Recordings"; f="$d/$(date +%F_%H-%M-%S).mp4"
mkdir -p "$d"
wf-recorder "$@" "${audio[@]}" -x yuv420p -p preset=veryfast -p crf=20 -f "$f" >/dev/null 2>&1 &
recorder=$!
trap 'kill -INT $recorder 2>/dev/null || true' INT TERM
while kill -0 $recorder 2>/dev/null; do wait $recorder || true; done
[ -s "$f" ] && echo "$f"
