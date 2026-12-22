pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool detail: false // true while the detail is open: refreshes more often
    property real cpu: 0
    property int temp: -1
    property real ram: 0
    property real ramGb: 0
    property real swap: 0
    property real swapGb: 0
    property int disk: 0
    property int diskGb: 0
    property var gpus: [] // { name, usage, temp, asleep }

    property bool hasBattery: false
    property int battery: 100
    property bool charging: false
    property int batteryMinutes: -1
    property int warned: 100 // lowest level already warned about since it was last charging

    property var lastSample: null
    property double lastNvidia: 0

    readonly property var bars: [{ name: "cpu", usage: cpu }, { name: "ram", usage: ram }]
        .concat(gpus.map(g => ({ name: g.name, usage: g.usage })))

    function warnLowBattery() {
        if (!hasBattery || charging) {
            if (warned < 100)
                Notifications.dismissGroup(I18n.t("battery"));
            warned = 100;
            return;
        }
        const level = [5, 15].find(l => battery <= l);
        if (level === undefined || level >= warned)
            return;
        warned = level;
        Notifications.dismissGroup(I18n.t("battery"));
        Quickshell.execDetached(["notify-send", "-u", "critical", "-a", I18n.t("battery"), I18n.t("low battery") + ", " + battery + "%", I18n.t("plug in the charger")]);
    }

    onDetailChanged: if (detail) slow.triggered()

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
        }
    }
    Timer {
        id: slow
        interval: root.detail ? 2000 : 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (script.running)
                return;
            // Polling an NVIDIA GPU keeps it awake, so do it often only while someone is watching.
            const askNvidia = root.detail || Date.now() - root.lastNvidia > 60000;
            if (askNvidia)
                root.lastNvidia = Date.now();
            script.command = [Quickshell.shellPath("scripts/usage.sh")].concat(askNvidia ? ["nvidia"] : []);
            script.running = true;
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const total = n.slice(0, 8).reduce((a, b) => a + b, 0);
            const free = n[3] + n[4];
            if (root.lastSample && total > root.lastSample.total)
                root.cpu = 100 * (1 - (free - root.lastSample.free) / (total - root.lastSample.total));
            root.lastSample = { total, free };
        }
    }
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const kb = k => Number((t.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) ?? [0, 0])[1]);
            const total = kb("MemTotal"), used = total - kb("MemAvailable");
            const st = kb("SwapTotal"), su = st - kb("SwapFree");
            root.ram = total ? 100 * used / total : 0;
            root.ramGb = used / 1048576;
            root.swap = st ? 100 * su / st : 0;
            root.swapGb = su / 1048576;
        }
    }
    Process {
        id: script
        stdout: StdioCollector {
            onStreamFinished: {
                const gpus = [];
                let bat = false;
                for (const l of text.trim().split("\n")) {
                    const c = l.split("|");
                    if (c[0] === "temp") {
                        root.temp = Number(c[1]);
                    } else if (c[0] === "disk") {
                        root.disk = Number(c[1]);
                        root.diskGb = Number(c[2]);
                    } else if (c[0] === "gpu") {
                        const before = root.gpus.find(g => g.name === c[1]);
                        if (c[2] === "same")
                            gpus.push(before && !before.asleep ? before : { name: c[1], usage: 0, temp: -1, asleep: false });
                        else
                            gpus.push({ name: c[1], usage: Number(c[2]) || 0, temp: c[3] ? Number(c[3]) : -1, asleep: c[2] === "asleep" });
                    } else if (c[0] === "bat") {
                        bat = true;
                        root.battery = Number(c[1]);
                        root.charging = c[2] === "Charging" || c[2] === "Full" || c[2] === "Not charging";
                        root.batteryMinutes = c[3] ? Number(c[3]) : -1;
                    }
                }
                root.gpus = gpus;
                root.hasBattery = bat;
                root.warnLowBattery();
            }
        }
    }
}
