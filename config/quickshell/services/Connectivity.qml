pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: root

    readonly property var adapter: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: adapter ? [...adapter.networks.values].filter(r => r.name)
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength) : []
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var devices: bt ? [...bt.devices.values].filter(d => d.paired || d.name !== d.address.replace(/:/g, "-"))
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name)) : []
    property bool nightLight: false
    property bool caffeine: false

    // Only scans while the list is visible, to save battery.
    function search(what) {
        if (adapter)
            adapter.scannerEnabled = what === "wifi";
        if (bt && bt.enabled)
            bt.discovering = what === "bluetooth";
    }
    function needsPassword(r) {
        return !r.known && r.security !== WifiSecurityType.Open && r.security !== WifiSecurityType.Owe;
    }

    // hyprsunset needed both the night light and the software brightness.
    onNightLightChanged: applySunset.restart()
    Connections {
        target: Settings
        function onWarmthChanged() { applySunset.restart(); }
    }
    Connections {
        target: Brightness
        function onSoftwareChanged() { applySunset.restart(); }
    }
    Timer {
        id: applySunset
        interval: 40
        onTriggered: {
            const needed = root.nightLight || Brightness.software < 100;
            if (needed !== sunset.running) {
                sunset.running = needed;
                return;
            }
            if (!needed)
                return;
            Quickshell.execDetached(["hyprctl", "hyprsunset"].concat(root.nightLight ? ["temperature", String(Settings.warmth)] : ["identity"]));
            Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(Brightness.software)]);
        }
    }
    // Also blocks automatic suspend, but not a manual one.
    Process {
        running: root.caffeine
        command: ["systemd-inhibit", "--what=idle", "--who=perigee", "--why=caffeine", "sleep", "infinity"]
    }
    Timer { id: settled; interval: 600; onTriggered: applySunset.restart() } // whatever changed while it was starting
    Process {
        id: sunset
        command: ["hyprsunset", "-g", String(Brightness.software)].concat(root.nightLight ? ["-t", String(Settings.warmth)] : ["-i"])
        onStarted: settled.restart()
        onExited: root.nightLight = false
    }
}
