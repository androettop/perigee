#!/usr/bin/env bash
# Installs or updates Perigee on Arch Linux.
#   install.sh [--yes] [--login-screen] [--browser=firefox|chromium|none]
# From a checkout it installs that copy; otherwise it downloads the latest release.
set -euo pipefail

RELEASE=${PERIGEE_RELEASE:-https://github.com/androettop/perigee/releases/latest/download/perigee.tar.gz}
yes=false login=false browser=
for arg; do
  case $arg in
    -y|--yes) yes=true ;;
    --login-screen) login=true ;;
    --browser=firefox|--browser=chromium|--browser=none) browser=${arg#*=} ;;
    *) echo "usage: install.sh [--yes] [--login-screen] [--browser=firefox|chromium|none]" >&2; exit 2 ;;
  esac
done

blue=$'\e[38;2;43;131;255m' red=$'\e[31m' dim=$'\e[2m' bold=$'\e[1m' off=$'\e[0m'
[ -t 1 ] || blue='' red='' dim='' bold='' off=''
tmp=$(mktemp -d) log=$(mktemp -t perigee-XXXX.log)
cleanup() { rm -rf "$tmp"; [ ! -t 1 ] || printf '\e[?25h'; }
trap cleanup EXIT

fail() { printf '\n  %s■ %s%s\n\n' "$red" "$1" "$off" >&2; exit 1; }
note() { printf '    %s%s%s\n' "$dim" "$1" "$off"; }

# ask <question>: true unless the answer is no
ask() {
  $yes && return
  local answer
  printf '  %s:%s %s %s[Y/n]%s ' "$blue$bold" "$off" "$1" "$dim" "$off"
  read -r answer < /dev/tty || fail "No terminal to ask on. Use --yes."
  [[ ! $answer =~ ^[nN] ]]
}

# Offers a browser only where there is none
choose_browser() {
  [ -z "$browser" ] && ! $yes || return 0
  ! grep -qs '^Categories=.*WebBrowser' /usr/share/applications/*.desktop ~/.local/share/applications/*.desktop \
    {/var/lib,~/.local/share}/flatpak/exports/share/applications/*.desktop || return 0
  local answer
  printf '  %s:%s Browser: %s1%s Firefox, %s2%s Chromium, %s3%s none %s[1]%s ' "$blue$bold" "$off" "$blue" "$off" "$blue" "$off" "$blue" "$off" "$dim" "$off"
  read -r answer < /dev/tty || fail "No terminal to ask on. Use --yes."
  case $answer in 2) browser=chromium ;; 3|[nN]*) browser=none ;; *) browser=firefox ;; esac
}

# step <text> <command...>: runs it quietly, with a bar while it works
step() {
  local text=$1 i=0 pid; shift
  "$@" >>"$log" 2>&1 </dev/null & pid=$!
  if [ -t 1 ]; then
    printf '\e[?25l'
    while kill -0 $pid 2>/dev/null; do
      printf '\r  %s%s%s %s ' "$blue" "$(bar $((i++ % 6)))" "$off" "$text"
      sleep 0.12
    done
    printf '\r\e[K\e[?25h'
  fi
  if ! wait $pid; then
    tail -n 15 "$log" >&2
    fail "$text failed. Full log: $log"
  fi
  printf '  %s■%s %s\n' "$blue" "$off" "$text"
}
bar() { local s='■     ■     '; printf '%s' "${s:$((6 - $1)):6}"; }

fetch() { curl -fsSL "$RELEASE" | tar xz -C "$tmp"; }
packages() { sudo pacman -Syu --noconfirm --needed $(< "$source/packages.txt"); }
install_browser() {
  sudo pacman -S --noconfirm --needed "$browser"
  # Chromium does not know that this desktop has a keyring
  [ "$browser" != chromium ] || [ -e ~/.config/chromium-flags.conf ] || echo "--password-store=gnome-libsecret" > ~/.config/chromium-flags.conf
  env -u BROWSER xdg-settings set default-web-browser "$browser.desktop"
  # Creates its profile, which the theme needs, so that it looks right from the first time
  [ "$browser" != firefox ] || [ -e ~/.config/mozilla ] || [ -e ~/.mozilla ] || timeout 20 firefox --headless --screenshot "$tmp/page.png" about:blank || true
}
services() {
  sudo systemctl enable --now bluetooth power-profiles-daemon
  # Only if nothing else manages the network
  systemctl -q is-active systemd-networkd iwd dhcpcd connman || sudo systemctl enable --now NetworkManager
}
configs() {
  local dir backup="$HOME/.config/perigee-backup/$(date +%F_%H-%M-%S)"
  for dir in "$source"/config/*/; do
    dir=$(basename "$dir")
    if [ -e "$HOME/.config/$dir" ] && ! diff -rq -x extras -x user.lua -x "user*.conf" "$source/config/$dir" "$HOME/.config/$dir" >/dev/null; then
      mkdir -p "$backup"
      mv "$HOME/.config/$dir" "$backup/"
    fi
    mkdir -p "$HOME/.config/$dir"
    cp -a "$source/config/$dir/." "$HOME/.config/$dir/"
    # These are not part of the release: they stay
    for own in "$backup/$dir"/{extras,user.lua,user*.conf}; do
      [ ! -e "$own" ] || cp -a "$own" "$HOME/.config/$dir/"
    done
  done
  mkdir -p ~/.local/state/perigee ~/.local/share/wallpapers ~/.cache/perigee/wallpapers
  [ ! -d "$backup" ] || echo "$backup" > "$tmp/backup"
}
# Nemo without the parts we do not need. Whatever the user already changed stays.
file_manager() {
  default() { [ -n "$(dconf read "$1")" ] || dconf write "$1" "$2"; }
  local state=/org/nemo/window-state view=/org/nemo/preferences terminal=/org/cinnamon/desktop/applications/terminal
  default $state/start-with-menu-bar false # Alt shows it
  default $state/start-with-status-bar false
  default $view/show-edit-icon-toolbar false
  default $view/show-compact-view-icon-toolbar false
  default $view/thumbnail-limit "uint64 4294967296" # 4 GB: with the 1 MB it has, videos get none
  default $terminal/exec "'kitty'"
  default $terminal/exec-arg "''"
}
# Only for what the user has not chosen
default_apps() {
  local app=$1 type; shift
  for type; do
    grep -qs "^$type=" ~/.config/mimeapps.list || xdg-mime default "$app" "$type"
  done
}
# Chinese, Japanese and Korean share characters but not their shape: without this they all look Korean
cjk_fonts() {
  local file=~/.config/fontconfig/conf.d/64-perigee-cjk.conf pair kind
  mkdir -p "${file%/*}"
  {
    echo '<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd"><fontconfig>'
    for pair in ja:JP zh-cn:SC zh-sg:SC zh-tw:TC zh-hk:HK ko:KR; do
      for kind in sans-serif:Sans serif:Serif; do
        printf '<match><test name="lang" compare="contains"><string>%s</string></test><test name="family"><string>%s</string></test><edit name="family" mode="append" binding="strong"><string>Noto %s CJK %s</string></edit></match>\n' \
          "${pair%:*}" "${kind%:*}" "${kind#*:}" "${pair#*:}"
      done
    done
    echo '</fontconfig>'
  } > "$file"
}
apps() {
  file_manager
  cjk_fonts
  /usr/bin/python3 "$source/tools/thumbnails-3mf.py" --install
  default_apps nemo.desktop inode/directory
  default_apps imv-dir.desktop image/{png,jpeg,gif,webp,bmp,tiff,avif,svg+xml}
  default_apps mpv.desktop video/{mp4,webm,x-matroska,quicktime,x-msvideo,mpeg}
  default_apps org.gnome.FileRoller.desktop application/{zip,x-7z-compressed,vnd.rar,x-tar,x-compressed-tar,x-xz-compressed-tar,x-zstd-compressed-tar}
}
# Kitty opens fish with oh-my-fish and our theme; the login shell stays as it is.
fish_setup() {
  if [ ! -d "$HOME/.local/share/omf" ]; then
    curl -fsSL https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install -o "$tmp/omf-install"
    fish "$tmp/omf-install" --noninteractive --yes
  fi
  mkdir -p "$HOME/.config/omf/themes"
  rm -rf "$HOME/.config/omf/themes/perigee"
  cp -a "$source/omf/perigee" "$HOME/.config/omf/themes/"
  fish -c "omf theme perigee"
}
reload() {
  hyprctl reload
  pkill -x qs || true
  hyprctl dispatch 'hl.dsp.exec_cmd("qs")'
}

printf '\n  %s:%sperigee%s\n' "$blue$bold" "$off$bold" "$off"
note "Hyprland with its own interface"
echo

[ "$EUID" != 0 ] || fail "Run it as your user, not as root."
command -v pacman >/dev/null || fail "This only works on Arch Linux."
command -v sudo >/dev/null || fail "sudo is missing."

note "It updates the system, installs the packages it needs and"
note "replaces ~/.config/{hypr,quickshell,kitty}, keeping a backup,"
note "and sets up fish with oh-my-fish for the terminal."
echo
ask "Continue?" || exit 0
choose_browser
sudo -n true 2>/dev/null || { [ -r /dev/tty ] && sudo -v < /dev/tty; } || fail "sudo is needed to install packages."
while sleep 50; do sudo -n true; done 2>/dev/null & keepalive=$!
trap 'kill $keepalive 2>/dev/null; cleanup' EXIT
echo

here=$(dirname "$(realpath "${BASH_SOURCE[0]:-/}")")
if [ -f "$here/packages.txt" ] && [ -d "$here/config" ]; then
  source=$here
else
  source=$tmp
  step "Latest release" fetch
fi
step "Packages" packages
step "Services" services
step "Passwords" sudo "$source/tools/keyring.sh"
step "Configuration" configs
step "Applications" apps
[ "${browser:-none}" = none ] || step "Browser" install_browser
step "Fish" fish_setup
[ ! -f "$tmp/backup" ] || note "Backup in $(sed "s|^$HOME|~|" "$tmp/backup")"

if $login || { ! $yes && ! systemctl -q is-enabled display-manager 2>/dev/null && { echo; ask "Add the login screen?"; }; }; then
  step "Login screen" sudo "$source/tools/login-screen.sh"
fi
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  step "Reload" reload
fi

echo
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  note "Done. Super+/ lists the shortcuts."
elif systemctl -q is-enabled display-manager 2>/dev/null; then
  note "Done. Reboot and log in to Hyprland. Super+/ lists the shortcuts."
else
  note "Done. Run start-hyprland from a console. Super+/ lists the shortcuts."
fi
echo
