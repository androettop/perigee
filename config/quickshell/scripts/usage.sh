#!/usr/bin/env bash
# usage.sh [nvidia]: hardware usage, one item per line, fields split by "|".
# Only reads sysfs, except for NVIDIA GPUs: those are queried only when asked to, and if awake.
# HC_ROOT is prepended to /sys and /proc, to simulate hardware in the VM.
root=${HC_ROOT:-} sys=$root/sys
shopt -s nullglob
value() { local x=; [ -r "$1" ] && read -r x 2>/dev/null < "$1"; printf '%s' "$x"; }

for h in "$sys"/class/hwmon/hwmon*; do
  case $(value "$h/name") in
    k10temp|coretemp|zenpower) t=$(value "$h/temp1_input"); [ -n "$t" ] && echo "temp|$((t / 1000))"; break ;;
  esac
done

for d in "$sys"/class/drm/card[0-9]/device; do
  case $(value "$d/vendor") in
    0x1002)
      t=; for f in "$d"/hwmon/hwmon*/temp1_input; do t=$(value "$f"); done
      echo "gpu|radeon|$(value "$d/gpu_busy_percent")|${t:+$((t / 1000))}" ;;
    0x10de)
      name=nvidia
      for f in "$root"/proc/driver/nvidia/gpus/*/information; do grep -q RTX "$f" && name=rtx; done
      if [ "$(value "$d/power/runtime_status")" != active ]; then
        echo "gpu|$name|asleep|"
      elif [ "${1:-}" = nvidia ]; then
        IFS=', ' read -r usage temp < <(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null)
        echo "gpu|$name|$usage|$temp"
      else
        echo "gpu|$name|same|"
      fi ;;
  esac
done

for b in "$sys"/class/power_supply/BAT*; do
  state=$(value "$b/status"); pct=$(value "$b/capacity"); min=
  if [ -r "$b/energy_now" ]; then
    e=$(value "$b/energy_now") f=$(value "$b/energy_full") p=$(value "$b/power_now")
  else
    e=$(value "$b/charge_now") f=$(value "$b/charge_full") p=$(value "$b/current_now")
  fi
  if [ "${p:-0}" -gt 0 ] 2>/dev/null; then
    case $state in
      Discharging) min=$((e * 60 / p)) ;;
      Charging) min=$(((f - e) * 60 / p)) ;;
    esac
  fi
  echo "bat|$pct|$state|$min"; break
done

read -r _ _ used _ pct _ < <(df -B1G --output=source,size,used,avail,pcent / | tail -1)
echo "disk|${pct%\%}|$used"
