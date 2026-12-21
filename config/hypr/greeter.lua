-- Hyprland for the login screen, started by greetd.
require("monitors")
require("input")
require("appearance")
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p /usr/local/share/perigee/quickshell/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)
