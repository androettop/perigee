import QtQuick
import qs.components
import qs.services

SettingsPage {
    SettingRow {
        name: I18n.t("on screenshot")
        Choices {
            value: Settings.saveScreenshots
            options: [{ name: I18n.t("copy only"), value: false }, { name: I18n.t("copy and save"), value: true }]
            onChosen: v => Settings.saveScreenshots = v
        }
    }
    ToggleRow { name: I18n.t("draw on it first"); on: Settings.editScreenshots; onToggled: Settings.editScreenshots = !Settings.editScreenshots }
    SettingRow {
        name: I18n.t("video audio")
        Choices {
            value: Settings.recordAudio
            options: [["no", "no audio"], ["system", "system audio"], ["microphone", "microphone"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
            onChosen: v => Settings.recordAudio = v
        }
    }
}
