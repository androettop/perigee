import QtQuick
import qs.components
import qs.services

SettingsPage {
    id: root
    readonly property var layout: Settings.keyboard.split(":")
    Component.onCompleted: SystemLocale.load()
    SettingRow {
        name: I18n.t("keyboard")
        Dropdown {
            width: parent.width
            options: SystemLocale.keyboards.filter(t => !t.variant).map(t => ({ value: t.layout, name: t.name }))
            value: root.layout[0]
            onChosen: v => Settings.keyboard = v + ":"
        }
    }
    SettingRow {
        name: I18n.t("variant")
        Dropdown {
            width: parent.width
            options: [{ value: "", name: I18n.t("standard") }].concat(SystemLocale.keyboards.filter(t => t.variant && t.layout === root.layout[0]).map(t => ({ value: t.variant, name: t.name })))
            value: root.layout[1]
            onChosen: v => Settings.keyboard = root.layout[0] + ":" + v
        }
    }
    SettingRow {
        name: I18n.t("try it")
        Field { width: parent.width; placeholder: I18n.t("type something here") }
    }
    SettingRow {
        name: I18n.t("login screen")
        Label {
            width: parent.width - apply.width - 12
            height: 34
            text: SystemLocale.failed === "keyboard" ? I18n.t("Could not change it.") : SystemLocale.consoleKeyboard === Settings.keyboard ? I18n.t("uses the same keyboard") : I18n.t("uses another keyboard") + (SystemLocale.consoleKeyboard ? " (" + SystemLocale.consoleKeyboard.replace(/:$/, "") + ")" : "")
            color: SystemLocale.failed === "keyboard" ? Theme.highlight : Theme.faint
        }
        Button {
            id: apply
            visible: SystemLocale.consoleKeyboard !== Settings.keyboard
            anchors.right: parent.right
            width: visible ? caption.implicitWidth + 26 : 0
            height: 34
            border { width: 1; color: Theme.line }
            onClicked: SystemLocale.setKeyboard(root.layout[0], root.layout[1])
            Label { id: caption; anchors.centerIn: parent; text: I18n.t(SystemLocale.busy === "keyboard" ? "applying…" : "use this one") }
        }
    }
    Divider {}
    SliderRow { name: I18n.t("mouse speed"); min: -1; max: 1; step: 0.05; value: Settings.sensitivity; text: (value > 0 ? "+" : "") + Math.round(value * 100); onMoved: v => Settings.sensitivity = v }
    ToggleRow { name: I18n.t("natural scrolling"); on: Settings.naturalScroll; onToggled: Settings.naturalScroll = !Settings.naturalScroll }
}
