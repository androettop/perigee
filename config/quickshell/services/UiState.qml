pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    property string panel: "" // "", open, clipboard, emoji, windows, theme, help, commands, exit, notifications, session
    property string monitor: ""
    readonly property string prompt: ({ open: "o", clipboard: "p", emoji: "e", theme: "t", help: "h", exit: "x" })[panel] ?? ""

    property bool settingsOpen: false
    property string settingsSection: "theme"

    property var message: null // { kind: "notice", app, text }
    property var level: null // { name, value, text }
    property bool showingLevel: false

    function open(which, place) {
        monitor = place ?? Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name;
        panel = which;
    }
    function toggle(which, place) {
        if (panel === which || (panel === "commands" && which === "open"))
            close();
        else
            open(which, place);
    }
    function openSettings(which) {
        close();
        if (which)
            settingsSection = which;
        settingsOpen = true;
    }
    function close() {
        panel = "";
    }
    function notify(app, text) {
        message = { kind: "notice", app, text };
        clock.interval = Settings.toastSeconds * 1000;
        clock.restart();
    }
    function showLevel(name, value, text) {
        if (panel === "notifications")
            return;
        level = { name, value, text };
        showingLevel = true;
        levelTimer.restart();
    }

    Timer { id: levelTimer; interval: 1500; onTriggered: root.showingLevel = false }
    Timer {
        id: clock
        onTriggered: root.message = null
    }
}
