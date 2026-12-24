#!/usr/bin/env bash
# Fake hardware for the VM: a Radeon, a sleeping RTX, a battery and a temperature sensor.
set -eu
root=~/.local/share/perigee-simulated; rm -rf "$root"
put() { mkdir -p "$(dirname "$root/$1")"; echo "$2" > "$root/$1"; }
put sys/class/hwmon/hwmon0/name k10temp; put sys/class/hwmon/hwmon0/temp1_input 51000
put sys/class/drm/card1/device/vendor 0x1002; put sys/class/drm/card1/device/gpu_busy_percent 35
put sys/class/drm/card1/device/hwmon/hwmon1/temp1_input 50000
put sys/class/drm/card1/device/device 0x73df; put sys/class/drm/card1/device/hwmon/hwmon1/freq1_input 1830000000
put sys/class/drm/card1/device/mem_info_vram_used 1395864371; put sys/class/drm/card1/device/mem_info_vram_total 12868124672
put sys/class/hwmon/hwmon2/name nvme; put sys/class/hwmon/hwmon2/temp1_input 40000
put sys/class/drm/card2/device/uevent PCI_SLOT_NAME=0; put sys/class/drm/card2/device/vendor 0x10de; put sys/class/drm/card2/device/power/runtime_status suspended
put proc/driver/nvidia/gpus/0/information "Model: NVIDIA GeForce RTX 3070 Ti"
bat=sys/class/power_supply/BAT0
put $bat/status Discharging; put $bat/capacity 82; put $bat/energy_now 48000000; put $bat/energy_full 58000000; put $bat/power_now 18000000
grep -q HC_ROOT ~/.bash_profile || sed -i "1i export HC_ROOT=$root" ~/.bash_profile

# All three power modes
sudo mkdir -p /etc/systemd/system/power-profiles-daemon.service.d
printf '[Service]\nEnvironment=POWER_PROFILE_DAEMON_FAKE_DRIVER=1\n' | sudo tee /etc/systemd/system/power-profiles-daemon.service.d/fake.conf >/dev/null

# A "claude" that only answers what the bar asks. The real one, in ~/.local/bin, takes precedence.
sudo tee /usr/local/bin/claude >/dev/null <<'END'
#!/usr/bin/env bash
[ $# -gt 0 ] || { echo "fake claude, in $PWD"; exec bash; }
out=~/.cache/claude-logged-out # create this file to simulate being logged out
case "$*" in
  "auth status") [ -e $out ] && echo '  "loggedIn": false,' || echo '  "loggedIn": true,'; exit;;
  "auth login") echo "fake claude: press Enter to log in"; read -r; rm -f $out; exit;;
esac
export LC_ALL=C
echo "Current session: 37% used · 2h of 5h · resets $(date -d '+3 hours' '+%b %-d, %-I:%M%P') (UTC)"
echo "Current week (all models): 91% used · day 4 of 7 · resets $(date -d '+3 days' '+%b %-d, %-I%P') (UTC)"
END
