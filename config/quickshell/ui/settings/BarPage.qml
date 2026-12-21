import QtQuick
import qs.components
import qs.services

SettingsPage {
    Repeater {
        model: [["showDate", "date"], ["showTray", "tray"], ["showBattery", "battery"], ["showClaude", "claude code"], ["showUsage", "resources"], ["showWeather", "weather"]]
        ToggleRow {
            required property var modelData
            name: I18n.t(modelData[1])
            on: Settings[modelData[0]]
            onToggled: Settings[modelData[0]] = !Settings[modelData[0]]
        }
    }
}
