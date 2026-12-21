import QtQuick
import qs.components
import qs.services

HoverDetail {
    id: root
    implicitWidth: bars.width + 16
    onOpenChanged: SystemUsage.detail = open

    MiniBars { id: bars; anchors.centerIn: parent; values: SystemUsage.bars.map(b => b.usage) }

    detail: Column {
        id: column
        Repeater {
            model: root.rows()
            UsageRow {
                required property var modelData
                width: column.width
                name: /^(cpu|ram|swap|disk|bat)$/.test(modelData[0]) ? I18n.t(modelData[0]) : modelData[0]
                usage: modelData[1]
                note: modelData[2]
                alert: modelData[3]
            }
        }
    }

    function rows() {
        const s = SystemUsage, degrees = t => t >= 0 ? Math.round(t) + "°" : "";
        const f = [["cpu", s.cpu, degrees(s.temp), s.cpu > 85],
            ["ram", s.ram, s.ramGb.toFixed(1) + " GB", s.ram > 85],
            ["swap", s.swap, s.swapGb.toFixed(1) + " GB", s.swap > 85]];
        for (const g of s.gpus)
            f.push([g.name, g.usage, g.asleep ? I18n.t("asleep") : degrees(g.temp), g.usage > 85]);
        f.push(["disk", s.disk, s.diskGb + " GB", s.disk > 85]);
        if (s.hasBattery)
            f.push(["bat", s.battery, s.batteryMinutes >= 0 ? Math.floor(s.batteryMinutes / 60) + " h " + String(s.batteryMinutes % 60).padStart(2, "0") : s.charging ? I18n.t("plugged in") : "", s.battery < 15 && !s.charging]);
        return f;
    }
}
