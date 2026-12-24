#!/usr/bin/env bash
# usage.sh [detail]: hardware usage, one item per line, fields split by "|".
# Only reads sysfs, except for NVIDIA GPUs. Asking those keeps them awake, so it is
# done only with "detail", or if they cannot sleep anyway.
# HC_ROOT is prepended to /sys and /proc, to simulate hardware in the VM.
root=${HC_ROOT:-} sys=$root/sys
shopt -s nullglob
value() { local x=; [ -r "$1" ] && read -r x 2>/dev/null < "$1"; printf '%s' "$x"; }

# The first of these files that has something
first() { local f x; for f; do x=$(value "$f"); [ -z "$x" ] || { printf '%s' "$x"; return; }; done; }

for h in "$sys"/class/hwmon/hwmon*; do
  case $(value "$h/name") in
    k10temp|coretemp|zenpower) t=$(value "$h/temp1_input"); [ -n "$t" ] && echo "temp|$((t / 1000))"; break ;;
  esac
done

# gpu|card|usage|temperature|MiB used|MiB in total|MHz
# usage is a percentage, nothing if unknown, "asleep", "same" (not asked) or "idle:" and the milliseconds it has been idle since it started
for d in "$sys"/class/drm/card[0-9]/device; do
  card=${d%/device} vendor=$(value "$d/vendor") state=$(value "$d/power/runtime_status")
  usage= temp= used= total= clock=
  # On ARM one of the cards only drives the screens: count just those that draw
  [ -n "$vendor" ] || grep -qsxE 'DRIVER=(asahi|msm.*|adreno|v3d|panfrost|panthor|lima)' "$d/uevent" || continue
  if [ "$state" = suspended ] || { [ "$vendor" = 0x10de ] && [ "$state" != active ]; }; then
    usage=asleep # reading anything else could wake it
  elif [ "$vendor" = 0x10de ]; then
    if [ "${1:-}" = detail ] || [ "$(value "$d/power/control")" = on ] || grep -qsx enabled "$card"-*/enabled; then
      slot=$(sed -n 's/^PCI_SLOT_NAME=//p' "$d/uevent" 2>/dev/null)
      IFS=', ' read -r usage temp used total clock < <(timeout 3 nvidia-smi ${slot:+-i "$slot"} --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,clocks.gr --format=csv,noheader,nounits 2>/dev/null)
    else
      usage=same
    fi
  elif [ "$vendor" = 0x1002 ] || [ "$vendor" = 0x8086 ]; then
    temp=$(first "$d"/hwmon/hwmon*/temp1_input); temp=${temp:+$((temp / 1000))}
    if [ "$vendor" = 0x1002 ]; then
      usage=$(value "$d/gpu_busy_percent")
      used=$(value "$d/mem_info_vram_used") total=$(value "$d/mem_info_vram_total")
      used=${used:+$((used / 1048576))} total=${total:+$((total / 1048576))}
      clock=$(first "$d"/hwmon/hwmon*/freq1_input); clock=${clock:+$((clock / 1000000))}
    else # the i915 driver, then xe
      usage=$(first "$card/gt/gt0/rc6_residency_ms" "$d/tile0/gt0/gtidle/idle_residency_ms"); usage=${usage:+idle:$usage}
      clock=$(first "$card/gt_act_freq_mhz" "$d/tile0/gt0/freq0/act_freq")
    fi
  fi
  echo "gpu|${card##*/}|$usage|$temp|$used|$total|$clock"
done

if [ "${1:-}" = detail ]; then
  sum=0 n=0
  for f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq; do read -r x < "$f" && sum=$((sum + x)) n=$((n + 1)); done
  [ $n = 0 ] || echo "freq|$((sum / n / 1000))"
  hottest=0
  for h in "$sys"/class/hwmon/hwmon*; do
    [ "$(value "$h/name")" = nvme ] || continue
    t=$(value "$h/temp1_input"); [ "${t:-0}" -le $hottest ] || hottest=$t
  done
  [ $hottest = 0 ] || echo "nvme|$((hottest / 1000))"
fi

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

read -r _ size used _ pct _ < <(df -B1G --output=source,size,used,avail,pcent / | tail -1)
echo "disk|${pct%\%}|$used|$size"
