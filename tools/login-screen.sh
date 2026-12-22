#!/usr/bin/env bash
# Sets up the greetd login screen: sudo tools/login-screen.sh [remove]
# It runs a root-owned copy of the config, so run it again after updating.
set -euo pipefail
[ "$EUID" = 0 ] && [ -n "${SUDO_USER:-}" ] || { echo "Run it with sudo from your user" >&2; exit 1; }
config=/etc/greetd/config.toml share=/usr/local/share/perigee state=/var/lib/perigee
if [ "${1:-}" = remove ]; then
  systemctl disable greetd
  [ ! -e "$config.orig" ] || mv "$config.orig" "$config"
  systemctl enable getty@tty1
  exit
fi

pacman -S --noconfirm --needed greetd rsync
home=$(getent passwd "$SUDO_USER" | cut -d: -f6)
install -d "$share"
rsync -a --delete --chown=root:root --chmod=D755,Fu=rwX,Fgo=rX "$home/.config/quickshell" "$home/.config/hypr" "$share/"

# The interface keeps a copy of the theme here (scripts/greeter.sh)
install -d -o "$SUDO_USER" -g "$SUDO_USER" -m755 "$state"
echo "$SUDO_USER" > "$state/user"

[ -e "$config.orig" ] || cp "$config" "$config.orig"
cat > "$config" <<T
[terminal]
vt = 1

[default_session]
user = "greeter"
command = "env HOME=$state XDG_CACHE_HOME=/tmp/perigee-greeter start-hyprland -- --config $share/hypr/greeter.lua"
T
"$(dirname "$(realpath "$0")")/keyring.sh"
systemctl enable greetd
