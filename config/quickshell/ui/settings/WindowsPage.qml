import QtQuick
import qs.components
import qs.services

SettingsPage {
    Repeater {
        model: ThemeKeys.sliders
        SliderRow {
            required property var modelData
            name: I18n.t(modelData.key === "opacity" ? "terminal opacity" : modelData.name)
            min: modelData.min
            max: modelData.max
            step: modelData.step
            value: Theme[modelData.key]
            text: modelData.format(value)
            onMoved: v => Theme[modelData.key] = v
        }
    }
    Divider {}
    SliderRow { name: I18n.t("workspaces"); min: 1; max: 10; step: 1; value: Settings.workspaces; onMoved: v => Settings.workspaces = v }
    ToggleRow { name: I18n.t("focus follows the mouse"); on: Settings.focusFollowsMouse; onToggled: Settings.focusFollowsMouse = !Settings.focusFollowsMouse }
}
