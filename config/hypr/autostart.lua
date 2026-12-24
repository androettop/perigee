hl.on("hyprland.start", function()
    -- Firefox, web pages and GTK apps read the dark theme from here. The accent is set by apply-theme.sh
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
    hl.exec_cmd("mkdir -p ~/.local/state/perigee ~/.local/share/wallpapers ~/.cache/perigee/wallpapers; ~/.config/quickshell/scripts/notifications.sh; exec qs")
    -- Clipboard history
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
