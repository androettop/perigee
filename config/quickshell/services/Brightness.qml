pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The display backlight or, without one, software brightness through hyprsunset (see Connectivity).
Singleton {
    id: root

    property bool ready: false
    property bool hasBacklight: false
    property int backlight: 0
    readonly property int value: hasBacklight ? backlight : Settings.brightness
    readonly property int software: ready && !hasBacklight ? Settings.brightness : 100

    function set(v) {
        v = Math.round(v);
        if (hasBacklight) {
            backlight = Math.max(1, Math.min(100, v));
            Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", backlight + "%"]);
        } else {
            Settings.brightness = Math.max(20, Math.min(100, v)); // any lower and it is too dark to undo
        }
    }
    function move(step) {
        set(value + step);
        UiState.showLevel("brightness", value, String(value));
    }

    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/,(\d+)%,/);
                if (m)
                    root.backlight = Number(m[1]);
                root.hasBacklight = !!m;
                root.ready = true;
            }
        }
    }
}
