import QtQuick
import qs.components
import qs.services

SettingsPage {
    id: page
    readonly property var parts: [["cpu", SystemUsage.cpuName || I18n.t("processor")],
        ...SystemUsage.gpus.map(g => SystemUsage.gpuNames[g.card]?.name || g.card).map(n => [n, n]), ["ram", I18n.t("memory")]]

    ToggleRow { name: I18n.t("date"); on: Settings.showDate; onToggled: Settings.showDate = !Settings.showDate }

    Divider {}
    Item {
        width: parent.width
        height: 28
        Label { height: 28; text: I18n.t("right side, from left to right"); font.bold: true }
        Button {
            visible: BarItems.changed
            anchors.right: parent.right
            width: resetLabel.implicitWidth + 26
            height: 28
            onClicked: Settings.barOrder = []
            Label { id: resetLabel; anchors.centerIn: parent; text: I18n.t("usual order"); color: Theme.muted }
        }
    }
    Column {
        width: parent.width
        Repeater {
            model: BarItems.order
            Rectangle {
                id: entry
                required property string modelData
                required property int index
                readonly property string setting: BarItems.entries[modelData]?.[1] ?? ""
                width: parent.width
                height: 38
                color: hover.hovered ? Qt.alpha(Theme.selection, 0.6) : "transparent"
                HoverHandler { id: hover }
                Mover { x: 0; step: -1; name: "above"; enabled: entry.index > 0 }
                Mover { x: 32; step: 1; name: "below"; enabled: entry.index < BarItems.order.length - 1 }
                Label { x: 78; width: parent.width - x - 60; height: parent.height; text: BarItems.title(entry.modelData); color: !entry.setting || Settings[entry.setting] ? Theme.ink : Theme.faint }
                Switch {
                    visible: entry.setting !== ""
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    on: entry.setting !== "" && Settings[entry.setting]
                    onToggled: Settings[entry.setting] = !Settings[entry.setting]
                }
                component Mover: Button {
                    property int step
                    property string name
                    y: 3; width: 32; height: 32
                    opacity: enabled ? 1 : 0.25
                    onClicked: BarItems.move(entry.modelData, step)
                    Icon { anchors.centerIn: parent; name: parent.name }
                }
            }
        }
    }

    Divider {}
    Label { height: 28; text: I18n.t("resources"); font.bold: true }
    Repeater {
        model: page.parts
        ToggleRow {
            required property var modelData
            name: modelData[1]
            on: !Settings.usageHidden.includes(modelData[0])
            onToggled: Settings.usageHidden = on ? [...Settings.usageHidden, modelData[0]] : Settings.usageHidden.filter(k => k !== modelData[0])
        }
    }
    Divider {}
    ToggleRow { name: I18n.t("percentage"); on: Settings.usagePercent; onToggled: Settings.usagePercent = !Settings.usagePercent }
    ToggleRow { name: I18n.t("temperature"); on: Settings.usageTemperature; onToggled: Settings.usageTemperature = !Settings.usageTemperature }
    ToggleRow { name: I18n.t("video memory"); on: Settings.usageVideoMemory; onToggled: Settings.usageVideoMemory = !Settings.usageVideoMemory }
    SettingRow {
        name: I18n.t("memory")
        Choices {
            value: Settings.usageMemory
            options: [["percent", "percentage"], ["used", "in use"], ["free", "free"], ["both", "in use / total"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
            onChosen: v => Settings.usageMemory = v
        }
    }

    Divider {}
    Label { height: 28; text: I18n.t("claude code"); font.bold: true }
    SettingRow {
        name: I18n.t("limits")
        Choices {
            value: Settings.claudeLimits
            options: [["both", "both"], ["session", "session"], ["week", "week"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
            onChosen: v => Settings.claudeLimits = v
        }
    }
}
