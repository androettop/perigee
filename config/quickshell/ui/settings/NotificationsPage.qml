import QtQuick
import qs.components
import qs.services

SettingsPage {
    ToggleRow { name: I18n.t("do not disturb"); on: Settings.doNotDisturb; onToggled: Settings.doNotDisturb = !Settings.doNotDisturb }
    SliderRow { name: I18n.t("time on screen"); min: 2; max: 30; step: 1; value: Settings.toastSeconds; text: value + " s"; onMoved: v => Settings.toastSeconds = v }
}
