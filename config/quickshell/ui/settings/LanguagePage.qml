import QtQuick
import qs.components
import qs.services

SettingsPage {
    Component.onCompleted: SystemLocale.load()
    SettingRow {
        name: I18n.t("system language")
        Dropdown {
            width: parent.width
            enabled: SystemLocale.busy === ""
            options: SystemLocale.languages
            value: SystemLocale.language
            text: SystemLocale.busy === "language" ? I18n.t("applying…") : SystemLocale.languageName(SystemLocale.language)
            onChosen: v => SystemLocale.setLanguage(v)
        }
    }
    SettingRow {
        name: ""
        Label {
            width: parent.width
            height: 34
            text: SystemLocale.failed === "language" ? I18n.t("Could not change it.") : SystemLocale.changed ? I18n.t("Apps will use it after you log in again.") : I18n.t("Asks for your password.")
            color: SystemLocale.failed === "language" ? Theme.highlight : Theme.faint
        }
    }
    SettingRow {
        name: I18n.t("desktop language")
        Choices {
            value: Settings.language
            options: [{ name: I18n.t("system"), value: "system" }, { name: "español", value: "es" }, { name: "english", value: "en" }]
            onChosen: v => Settings.language = v
        }
    }
}
