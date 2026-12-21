#!/usr/bin/env bash
# keyboards.sh <en|es>: every keyboard layout, one per line: layout, variant and translated name, split by tabs
list=/usr/share/X11/xkb/rules/base.lst
export LC_ALL LANGUAGE=${1:-en} TEXTDOMAIN=xkeyboard-config
LC_ALL=$(locale -a | grep -viE '^(C|POSIX)' | grep -m1 -i utf) # gettext does nothing without a real locale
while IFS='|' read -r d v n; do
  printf '%s\t%s\t%s\n' "$d" "$v" "$(gettext "$n")"
done < <(awk '
  /^!/ { section = $2; next }
  section == "layout" && $1 != "custom" { d = $1; sub(/^ *[^ ]+ +/, ""); print d "||" $0 }
  section == "variant" { v = $1; d = $2; sub(/:$/, "", d); sub(/^ *[^ ]+ +[^ ]+ +/, ""); print d "|" v "|" $0 }' "$list")
