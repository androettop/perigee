import QtQuick
import qs.components
import qs.services
import qs.ui

SettingsPage {
    Label { text: I18n.t("accent"); color: Theme.faint }
    AccentPicker { withField: true }
    Divider {}
    Label { text: I18n.t("font"); color: Theme.faint }
    Grid {
        id: fonts
        width: parent.width
        columns: Math.max(1, Math.floor((width + 8) / 152))
        spacing: 8
        Repeater {
            model: Theme.fonts
            Button {
                id: face
                required property var modelData
                width: Math.floor((fonts.width + 8) / fonts.columns) - 8
                height: 40
                border { width: 1; color: Theme.selectedFont.name === modelData.name ? Theme.highlight : Theme.line }
                onClicked: Theme.typeface = modelData.name
                Label { x: 11; height: parent.height; text: face.modelData.name; font.family: face.modelData.family; font.pixelSize: face.modelData.fontSize }
            }
        }
    }
    Divider {}
    ToggleRow { name: I18n.t("animations"); on: Settings.animations; onToggled: Settings.animations = !Settings.animations }
}
