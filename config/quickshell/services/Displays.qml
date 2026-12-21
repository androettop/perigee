pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Every change reverts by itself unless confirmed in time.
Singleton {
    id: root
    property var entries: []
    property var previous: null
    property int secondsLeft: 0

    function load() {
        query.running = true;
    }
    function scales(m) { // Hyprland rejects scales that give fractional sizes
        return [1, 1.25, 1.5, 1.6, 2].filter(e => Number.isInteger(m.width / e) && Number.isInteger(m.height / e));
    }
    function change(m, mode, scale) {
        if (!previous)
            previous = Settings.monitors;
        secondsLeft = 12;
        const [w, h] = mode.split("@")[0].split("x").map(Number);
        if (!Number.isInteger(w / scale) || !Number.isInteger(h / scale))
            scale = 1;
        Settings.monitors = Object.assign({}, Settings.monitors, { [m.name]: `${mode}|${m.x}x${m.y}|${scale}` });
        reread.restart();
    }
    function keep() {
        previous = null;
        secondsLeft = 0;
    }
    function revert() {
        if (previous)
            Settings.monitors = previous;
        keep();
        reread.restart();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.secondsLeft > 0
        onTriggered: if (--root.secondsLeft === 0) root.revert()
    }
    Timer { id: reread; interval: 1200; onTriggered: root.load() }
    Process {
        id: query
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = JSON.parse(text).map(m => {
                const mode = `${m.width}x${m.height}@${m.refreshRate.toFixed(2)}`;
                const modes = [...new Set(m.availableModes.map(x => x.replace("Hz", "")))];
                return Object.assign(m, { mode: mode, modes: modes.includes(mode) ? modes : [mode, ...modes] });
            })
        }
    }
}
