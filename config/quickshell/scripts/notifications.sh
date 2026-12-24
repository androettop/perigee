#!/usr/bin/env bash
# Keeps the notifications for Perigee. Without this, one that arrives before the interface is up
# starts any other notification program installed (mako, dunst...), which then keeps them all.
# D-Bus holds the notification while the program below "starts", and delivers it when the interface is ready.
# The file is in the runtime folder, so other desktops never see it.
services=${XDG_RUNTIME_DIR:?}/dbus-1/services
mkdir -p "$services"
printf '[D-BUS Service]\nName=org.freedesktop.Notifications\nExec=/usr/bin/sleep 30\n' > "$services/org.freedesktop.Notifications.service"
systemctl --user stop mako dunst swaync 2>/dev/null
busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig # after stopping them: it does not replace a service in use
exit 0
