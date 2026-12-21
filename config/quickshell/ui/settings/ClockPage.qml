import QtQuick
import qs.components
import qs.services

SettingsPage {
    SettingRow {
        name: I18n.t("clocks")
        Column {
            width: parent.width
            Repeater {
                model: Settings.clocks
                Item {
                    id: clock
                    required property string modelData
                    readonly property var place: Clocks.zones.find(z => z.zone === modelData)
                    width: parent.width
                    height: 34
                    Flag { anchors.verticalCenter: parent.verticalCenter; country: clock.place?.flag ?? "" }
                    Label { x: 40; height: 34; text: clock.place ? I18n.t(clock.place.name) : clock.modelData }
                    Button {
                        visible: Settings.clocks.length > 1
                        anchors.right: parent.right
                        y: 1; width: 32; height: 32
                        onClicked: Settings.clocks = Settings.clocks.filter(r => r !== clock.modelData)
                        Icon { anchors.centerIn: parent; name: "cross" }
                    }
                }
            }
            Dropdown {
                width: parent.width
                text: I18n.t("add")
                options: Clocks.zones.filter(z => !Settings.clocks.includes(z.zone)).map(z => ({ name: I18n.t(z.name), value: z.zone }))
                onChosen: z => Settings.clocks = [...Settings.clocks, z]
            }
        }
    }
    Divider {}
    SettingRow {
        name: I18n.t("weather city")
        Field {
            width: parent.width
            value: Settings.city
            placeholder: I18n.t("city, state or country")
            onAccepted: t => Settings.city = t
            Label {
                anchors { right: parent.right; rightMargin: 12 }
                height: 34
                visible: Weather.notFound || Weather.place?.request === Settings.city.trim()
                text: Weather.notFound ? I18n.t("not found") : Weather.place?.region ?? ""
                color: Weather.notFound ? Theme.highlight : Theme.faint
            }
        }
    }
}
