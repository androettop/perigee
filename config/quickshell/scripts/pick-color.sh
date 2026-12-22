#!/usr/bin/env bash
# pick-color.sh <app> <copied> <use as accent>: copies the color of a point of the screen; the notification can make it the accent
color=$(hyprpicker -b -l -f hex 2>/dev/null | grep -oE '#[0-9a-f]{6}' | tail -1) || exit 0
[ -n "$color" ] || exit 0
wl-copy -- "$color" >/dev/null 2>&1
[ -z "$(notify-send -a "$1" -A accent="$3" "$color $2")" ] || qs ipc call theme accent "$color"
