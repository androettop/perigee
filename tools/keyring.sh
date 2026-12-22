#!/usr/bin/env bash
# Opens the password keyring with the login password: sudo tools/keyring.sh
# The other login screens already do it by themselves.
set -euo pipefail
[ "$EUID" = 0 ] || { echo "Run it with sudo" >&2; exit 1; }
add() { # add <service> <line...>
  local file=/etc/pam.d/$1; shift
  [ -e "$file" ] && ! grep -q pam_gnome_keyring "$file" || return 0
  printf '%s\n' "$@" >> "$file"
}
# With the dash, a missing module is ignored
for service in login greetd; do
  add $service "-auth       optional     pam_gnome_keyring.so" "-session    optional     pam_gnome_keyring.so auto_start"
done
add passwd "-password   optional     pam_gnome_keyring.so" # they change together
