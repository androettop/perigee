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
    property real ramTotalGb: 0
    property real swap: 0
    property real swapTotalGb: 0
    property real swapGb: 0
    property string load: ""
    property real download: 0 // bytes per second
    property real upload: 0
    property var lastNetwork: null
    property var topCpu: [] // { name, value }: percentage of the whole processor
    property var topMemory: [] // in MB
    property int mhz: 0
    property int nvme: -1
    property string cpuName: ""
    property string cpuBrand: "" // a key of Theme.brands, or nothing
    property int disk: 0
    property int diskGb: 0
    property int diskTotalGb: 0
    property var gpus: [] // { card, usage, temp, usedMb, totalMb, mhz, asleep, idle }; -1 is unknown
    property var gpuNames: ({}) // card -> { brand, name }

    property bool hasBattery: false
    property int battery: 100
    property bool charging: false
    property int batteryMinutes: -1
    property int warned: 100 // lowest level already warned about since it was last charging

    property var lastSample: null
    property double lastNvidia: 0

    // Intel only tells for how long the GPU has been idle, so its usage takes two readings.
    function busy(idle, before) {
        const time = Date.now() - (before?.idle?.time ?? 0);
        if (!before?.idle || time <= 0)
            return 0;
        return Math.max(0, Math.min(100, 100 * (1 - (idle - before.idle.ms) / time)));
    }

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

    onDetailChanged: if (detail) {
        loadavg.reload();
        lastNetwork = null;
        netdev.reload();
        slow.triggered();
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            if (root.detail) {
                loadavg.reload();
                netdev.reload();
            }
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
            // Asking an NVIDIA GPU keeps it awake, so do it often only while someone is watching.
            const askNvidia = root.detail || Date.now() - root.lastNvidia > 60000;
            if (askNvidia)
                root.lastNvidia = Date.now();
            script.command = [Quickshell.shellPath("scripts/usage.sh")].concat(askNvidia ? ["detail"] : []);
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
            root.ramTotalGb = total / 1048576;
            root.swap = st ? 100 * su / st : 0;
            root.swapGb = su / 1048576;
            root.swapTotalGb = st / 1048576;
        }
    }
    FileView {
        id: loadavg
        path: "/proc/loadavg"
        onLoaded: root.load = text().split(" ").slice(0, 3).join(" ")
    }
    FileView {
        id: netdev
        path: "/proc/net/dev"
        onLoaded: {
            // Only real cards: what goes through a VPN or a container goes through them too
            let down = 0, up = 0;
            for (const l of text().split("\n")) {
                const m = /^\s*((?:en|eth|wl|ww|usb)\S*):\s*(.+)$/.exec(l);
                if (!m)
                    continue;
                const n = m[2].split(/\s+/).map(Number);
                down += n[0];
                up += n[8];
            }
            const time = Date.now(), before = root.lastNetwork;
            const rate = (a, b) => before && time > before.time ? Math.max(0, (a - b) * 1000 / (time - before.time)) : 0;
            root.download = rate(down, before?.down);
            root.upload = rate(up, before?.up);
            root.lastNetwork = { down, up, time };
        }
    }
    Process {
        running: root.detail
        command: [Quickshell.shellPath("scripts/processes.sh")]
        stdout: SplitParser {
            onRead: line => {
                const [kind, ...rest] = line.split("|");
                const list = rest.filter(x => x).map(x => ({ name: x.slice(x.indexOf(" ") + 1), value: Number(x.split(" ")[0]) }));
                if (kind === "cpu")
                    root.topCpu = list;
                else
                    root.topMemory = list;
            }
        }
    }
    Process {
        running: true
        command: [Quickshell.shellPath("scripts/hardware.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = {};
                for (const l of text.trim().split("\n")) {
                    const c = l.split("|");
                    if (c[0] === "cpu") {
                        root.cpuBrand = c[1];
                        root.cpuName = c[2];
                    } else if (c[0] === "gpu") {
                        names[c[1]] = { brand: c[2], name: c[3] };
                    }
                }
                root.gpuNames = names;
            }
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
                        root.diskTotalGb = Number(c[3]);
                    } else if (c[0] === "freq") {
                        root.mhz = Number(c[1]);
                    } else if (c[0] === "nvme") {
                        root.nvme = Number(c[1]);
                    } else if (c[0] === "gpu") {
                        const before = root.gpus.find(g => g.card === c[1]);
                        const number = x => x && isFinite(x) ? Math.round(Number(x)) : -1;
                        if (c[2] === "same" && before && !before.asleep) {
                            gpus.push(before);
                            continue;
                        }
                        const idle = c[2].startsWith("idle:") ? { ms: Number(c[2].slice(5)), time: Date.now() } : null;
                        gpus.push({ card: c[1], usage: idle ? root.busy(idle.ms, before) : c[2] && isFinite(c[2]) ? Number(c[2]) : -1, temp: number(c[3]),
                            usedMb: number(c[4]), totalMb: number(c[5]), mhz: number(c[6]), asleep: c[2] === "asleep", idle });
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
