#!/usr/bin/env bash
# The programs that use a camera, one line every 2 seconds: "name<tab>camera|...", or an empty one.
# Looking for who has it open is slow, so it is done only when the driver says somebody does.
shopt -s nullglob
while :; do
  users=
  for f in /sys/class/video4linux/video*/device/driver/module/refcnt; do
    read -r n < "$f" && [ "$n" -gt 0 ] || continue
    users=$(find /proc/[0-9]*/fd -lname '/dev/video*' 2>/dev/null | cut -d/ -f3 | sort -u | while read -r pid; do
      read -r name 2>/dev/null < "/proc/$pid/comm"
      # PipeWire opens it for others, which services/Privacy.qml sees by itself
      case $name in pipewire|wireplumber|'') ;; *)
        card=$(find "/proc/$pid/fd" -lname '/dev/video*' -printf '%l\n' 2>/dev/null | head -1)
        read -r card 2>/dev/null < "/sys/class/video4linux/${card##*/}/name" || card=
        printf '%s\t%s\n' "$name" "$card" ;;
      esac
    done | sort -u | paste -sd '|')
    break
  done
  echo "$users" || exit
  sleep 2
done
