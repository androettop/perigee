import QtQuick
import qs.components
import qs.services

SettingsPage {
    Rectangle {
        visible: Displays.secondsLeft > 0
        width: parent.width
        height: 46
        color: Theme.selection
        border { width: 1; color: Theme.highlight }
        Label { x: 14; height: 46; text: I18n.t("Does it look right?") }
        Row {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 8
            Button { width: keepLabel.implicitWidth + 26; height: 34; onClicked: Displays.keep(); Label { id: keepLabel; anchors.centerIn: parent; text: I18n.t("keep"); color: Theme.highlight } }
            Button { width: undoLabel.implicitWidth + 26; height: 34; onClicked: Displays.revert(); Label { id: undoLabel; anchors.centerIn: parent; text: I18n.t("undo") + " (" + Displays.secondsLeft + ")" } }
        }
    }
    Repeater {
        model: Displays.entries
        SettingsPage {
            id: display
            required property var modelData
            Label { height: 28; text: display.modelData.name; font.bold: true }
            SettingRow {
                name: I18n.t("resolution")
                Dropdown {
                    width: parent.width
                    value: display.modelData.mode
                    options: display.modelData.modes.map(m => ({ value: m, name: m.replace("x", " x ").replace("@", "   ").replace(/\.00$/, "") + " Hz" }))
                    onChosen: m => Displays.change(display.modelData, m, display.modelData.scale)
                }
            }
            SettingRow {
                name: I18n.t("scale")
                Choices {
                    value: display.modelData.scale
                    options: Displays.scales(display.modelData).map(e => ({ value: e, name: Math.round(e * 100) + "%" }))
                    onChosen: e => Displays.change(display.modelData, display.modelData.mode, e)
                }
            }
        }
    }
    Divider {}
    SliderRow { name: I18n.t("lock after"); min: 0; max: 60; step: 1; value: Settings.lockMinutes; text: value ? value + " min" : I18n.t("never"); onMoved: v => Settings.lockMinutes = v }
    SliderRow { name: I18n.t("screen off after"); min: 0; max: 60; step: 1; value: Settings.screenOffMinutes; text: value ? value + " min" : I18n.t("never"); onMoved: v => Settings.screenOffMinutes = v }
    SliderRow { name: I18n.t("suspend after"); min: 0; max: 120; step: 5; value: Settings.suspendMinutes; text: value ? value + " min" : I18n.t("never"); onMoved: v => Settings.suspendMinutes = v }
    Divider {}
    ToggleRow { name: I18n.t("night light"); on: Connectivity.nightLight; onToggled: Connectivity.nightLight = !Connectivity.nightLight }
    SettingRow {
        name: I18n.t("turn it on")
        Choices {
            value: Settings.nightSchedule
            options: [["no", "by hand"], ["hours", "at set times"], ["sun", "at sunset"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
            onChosen: v => Settings.nightSchedule = v
        }
    }
    NightTime { name: I18n.t("from"); value: Connectivity.night.from; onMoved: v => Settings.nightFrom = v }
    NightTime { name: I18n.t("until"); value: Connectivity.night.to; onMoved: v => Settings.nightTo = v }
    SliderRow { name: I18n.t("warmth"); min: 6000; max: 2500; step: 100; value: Settings.warmth; text: value + " K"; onMoved: v => Settings.warmth = v }
    Label {
        height: 34
        color: Theme.faint
        text: Settings.nightSchedule !== "sun" ? "" : Weather.data ? I18n.t("sunset and sunrise in") + " " + Weather.data.place : I18n.t("without a city it uses these times: set yours in the clock page")
    }

    component NightTime: SliderRow {
        min: 0; max: 1435; step: 5
        enabled: Settings.nightSchedule === "hours" || Settings.nightSchedule === "sun" && !Weather.data
        opacity: enabled ? 1 : 0.45
        text: String(Math.floor(value / 60)).padStart(2, "0") + ":" + String(value % 60).padStart(2, "0")
    }
}
