pragma Singleton

import QtQuick
import Quickshell

// What the right side of the bar holds, from left to right.
Singleton {
    id: root

    readonly property var usual: ["privacy", "tray", "battery", "claude", "resources", ...Extras.bar.map(e => "extra:" + e.name), "weather", "notifications"]
    // The order the user chose. What is new since then goes after its usual neighbor.
    readonly property var order: {
        const l = Settings.barOrder.filter(k => usual.includes(k));
        usual.forEach((k, i) => {
            if (!l.includes(k))
                l.splice(i ? l.indexOf(usual[i - 1]) + 1 : 0, 0, k);
        });
        return l;
    }
    readonly property bool changed: order.join() !== usual.join()

    // Its name in the settings, and the setting that shows it if it has one
    readonly property var entries: ({
        privacy: ["microphone, camera and screen in use", "showPrivacy"], tray: ["tray", "showTray"], battery: ["battery", "showBattery"],
        claude: ["claude code", "showClaude"], resources: ["resources", "showUsage"], weather: ["weather", "showWeather"], notifications: ["notifications", ""]
    })
    function extra(key) {
        return key.startsWith("extra:") ? Extras.bar.find(e => "extra:" + e.name === key) ?? null : null;
    }
    function title(key) {
        return extra(key)?.title ?? I18n.t(entries[key]?.[0] ?? "");
    }
    function move(key, step) {
        const l = [...order], from = l.indexOf(key), to = from + step;
        if (from < 0 || to < 0 || to >= l.length)
            return;
        l.splice(to, 0, l.splice(from, 1)[0]);
        Settings.barOrder = l;
    }
}
