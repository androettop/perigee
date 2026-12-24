import QtQuick
import qs.components
import qs.services

HoverDetail {
    id: root
    implicitWidth: summary.width + 16
    detailWidth: 440
    onOpenChanged: SystemUsage.detail = open

    readonly property var cpu: ({ kind: "cpu", brand: SystemUsage.cpuBrand, name: SystemUsage.cpuName, usage: SystemUsage.cpu, temp: SystemUsage.temp })
    readonly property var ram: ({ kind: "ram", brand: "", name: "", usage: SystemUsage.ram, temp: -1 })
    readonly property var gpus: SystemUsage.gpus.map(g => Object.assign({ kind: "gpu", brand: "", name: "" }, SystemUsage.gpuNames[g.card], g))

    function gb(n) {
        return n.toFixed(n < 100 ? 1 : 0);
    }
    function ghz(mhz) {
        return mhz >= 1000 ? (mhz / 1000).toFixed(2) + " GHz" : mhz + " MHz";
    }
    function speed(bytes) {
        return bytes >= 1e6 ? (bytes / 1e6).toFixed(1) + " MB/s" : Math.round(bytes / 1e3) + " KB/s";
    }
    function level(usage) {
        return usage >= 85 ? Theme.hot : usage >= 60 ? Theme.warm : Theme.ink;
    }
    function heat(temp) {
        return temp >= 80 ? Theme.hot : temp >= 60 ? Theme.warm : Theme.muted;
    }

    component BrandIcon: Icon {
        property var item
        property bool plain: false // only the color of the brand
        name: item.brand && !plain ? item.brand : item.kind
        color: Theme.brands[item.brand] ?? Theme.muted
        opacity: item.asleep ? 0.5 : 1
    }

    // What the bar shows: the reading, the longest it can be, and the temperature
    function reading(item) {
        const s = SystemUsage, percent = item.usage < 0 ? "–" : Math.round(item.usage) + "%";
        if (item.kind === "ram") {
            const total = gb(s.ramTotalGb), used = gb(s.ramGb), free = gb(s.ramTotalGb - s.ramGb);
            return { percent: [percent, "100%"], used: [used + " GB", total + " GB"], free: [free + " GB", total + " GB"], both: [used + "/" + total + " GB", total + "/" + total + " GB"] }[Settings.usageMemory] ?? [percent, "100%"];
        }
        const parts = Settings.usagePercent ? [[percent, "100%"]] : [];
        if (Settings.usageVideoMemory && item.totalMb > 0)
            parts.push([gb(item.usedMb / 1024) + " GB", gb(item.totalMb / 1024) + " GB"]);
        return [parts.map(p => p[0]).join(" "), parts.map(p => p[1]).join(" ")];
    }
    readonly property var all: [cpu, ...gpus, ram]
    readonly property var parts: all.filter(i => !Settings.usageHidden.includes(i.kind === "gpu" ? i.name || i.card : i.kind))

    Row {
        id: summary
        anchors.centerIn: parent
        spacing: 12
        Icon { visible: root.parts.length === 0; anchors.verticalCenter: parent.verticalCenter; name: "cpu" } // the panel stays at hand
        Repeater {
            model: root.parts.length // a number, so that new readings do not rebuild the items
            Row {
                id: meter
                height: Theme.barHeight // also with nothing but the icon
                required property int index
                readonly property var item: root.parts[index] ?? root.ram
                readonly property var reading: root.reading(item)
                BrandIcon { anchors.verticalCenter: parent.verticalCenter; item: meter.item; plain: meter.item.kind === "cpu" && root.gpus.some(g => g.brand === meter.item.brand) } // an Intel processor and its GPU
                Label {
                    visible: text !== ""
                    width: Math.ceil(longest.advanceWidth) + 3 // always the same, so the bar does not move
                    height: Theme.barHeight
                    horizontalAlignment: Text.AlignRight
                    text: meter.reading[0]
                    color: meter.item.usage < 0 ? Theme.faint : root.level(meter.item.usage)
                    TextMetrics { id: longest; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: meter.reading[1] }
                }
                Label {
                    visible: Settings.usageTemperature && meter.item.temp >= 0
                    height: Theme.barHeight
                    leftPadding: 7
                    text: meter.item.temp + "°"
                    color: root.heat(meter.item.temp)
                }
            }
        }
    }

    detail: Column {
        id: panel
        Flow {
            id: cells
            readonly property int count: 2 + root.gpus.length
            width: parent.width
            spacing: 20
            Repeater {
                model: cells.count
                Item {
                    id: cell
                    required property int index
                    readonly property var item: index === 0 ? root.cpu : index === 1 ? root.ram : root.gpus[index - 2] ?? root.ram
                    readonly property var facts: {
                        const s = SystemUsage, i = item;
                        if (i.kind === "cpu")
                            return [["freq", s.mhz ? root.ghz(s.mhz) : ""], [I18n.t("load"), s.load]];
                        if (i.kind === "ram")
                            return [[I18n.t("in use"), root.gb(s.ramGb) + " / " + root.gb(s.ramTotalGb) + " GB"], ["swap", s.swapTotalGb ? root.gb(s.swapGb) + " / " + root.gb(s.swapTotalGb) + " GB" : ""]];
                        return [["vram", i.totalMb > 0 ? root.gb(i.usedMb / 1024) + " / " + root.gb(i.totalMb / 1024) + " GB" : ""], ["freq", i.mhz >= 0 ? root.ghz(i.mhz) : ""]];
                    }
                    width: index === cells.count - 1 && index % 2 === 0 ? cells.width : (cells.width - cells.spacing) / 2 // no holes
                    height: 122
                    BrandIcon { id: brand; y: 4; item: cell.item }
                    Label { id: title; x: brand.width + 8; height: 24; text: cell.item.kind; font.bold: true }
                    Label { anchors { left: title.right; leftMargin: 8; right: parent.right } height: 24; text: cell.item.name; color: Theme.muted }
                    Label {
                        id: number
                        y: 26; height: 36
                        text: cell.item.asleep ? I18n.t("asleep") : cell.item.usage < 0 ? "–" : Math.round(cell.item.usage) + "%"
                        color: cell.item.usage < 0 ? Theme.faint : root.level(cell.item.usage)
                        font { pixelSize: cell.item.asleep ? Theme.fontSize : Theme.fontSize * 2; bold: !cell.item.asleep }
                    }
                    Label { visible: cell.item.temp >= 0; anchors.right: parent.right; y: 32; height: 26; text: cell.item.temp + "°"; color: root.heat(cell.item.temp) }
                    Rectangle {
                        y: 66
                        width: parent.width
                        height: 4
                        color: Theme.track
                        Rectangle { width: parent.width * Math.max(0, Math.min(100, cell.item.usage)) / 100; height: 4; color: root.level(cell.item.usage) }
                    }
                    Column {
                        y: 75
                        width: parent.width
                        Repeater {
                            model: 2
                            FactRow { required property int index; height: 24; name: cell.facts[index][0]; value: cell.facts[index][1] }
                        }
                    }
                }
            }
        }
        Item { width: 1; height: 10 }
        Divider {}
        Item { width: 1; height: 6 }
        // What uses the most processor, and the most memory
        Row {
            spacing: cells.spacing
            Repeater {
                model: 2
                Column {
                    id: ranking
                    required property int index
                    readonly property var list: index ? SystemUsage.topMemory : SystemUsage.topCpu
                    width: (panel.width - cells.spacing) / 2
                    Repeater {
                        model: 3
                        Item {
                            required property int index
                            readonly property var entry: ranking.list[index] ?? null
                            width: ranking.width
                            height: 24
                            Label { width: parent.width - amount.width - 8; height: 24; text: parent.entry?.name ?? ""; color: Theme.muted }
                            Label {
                                id: amount
                                anchors.right: parent.right
                                height: 24
                                text: !parent.entry ? "" : ranking.index ? (parent.entry.value >= 1000 ? root.gb(parent.entry.value / 1024) + " GB" : parent.entry.value + " MB") : parent.entry.value + "%"
                            }
                        }
                    }
                }
            }
        }
        Item { width: 1; height: 6 }
        Divider {}
        Item { width: 1; height: 6 }
        FactRow { name: I18n.t("network"); value: "↓ " + root.speed(SystemUsage.download) + "  ↑ " + root.speed(SystemUsage.upload) }
        FactRow { name: I18n.t("disk"); value: SystemUsage.diskGb + " / " + SystemUsage.diskTotalGb + " GB  " + SystemUsage.disk + "%" + (SystemUsage.nvme >= 0 ? "  " + SystemUsage.nvme + "°" : "") }
        FactRow {
            name: I18n.t("battery")
            value: {
                const s = SystemUsage, m = s.batteryMinutes;
                return !s.hasBattery ? "" : s.battery + "%" + (m >= 0 ? "  " + Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") : s.charging ? "  " + I18n.t("plugged in") : "");
            }
        }
    }
}
