import QtQuick
import qs.components
import qs.services

HoverDetail {
    id: root
    readonly property var d: Weather.data
    readonly property var sky: Weather.sky(d?.code ?? 3, d?.night ?? false)
    implicitWidth: now.width + 16
    detailWidth: 296

    Row {
        id: now
        anchors.centerIn: parent
        spacing: 7
        Icon { anchors.verticalCenter: parent.verticalCenter; name: root.sky.icon; color: Theme.ink }
        Label { height: Theme.barHeight; text: (root.d?.degrees ?? "–") + "°" }
    }

    detail: Column {
        id: all

        Item {
            width: parent.width
            height: 30
            Label { width: parent.width - status.width - 12; height: 26; text: root.d?.place ?? ""; font.bold: true }
            Label { id: status; anchors.right: parent.right; height: 26; text: I18n.t(root.sky.name); color: Theme.muted }
        }
        FactRow { name: I18n.t("feels like"); value: root.d.feelsLike + "°" }
        FactRow { name: I18n.t("rain"); value: root.d.days[0].rain + "%" }
        FactRow { name: I18n.t("humidity"); value: root.d.humidity + "%" }
        FactRow { name: I18n.t("wind"); value: root.d.wind + " km/h" }
        FactRow { name: "uv"; value: root.d.uv }
        FactRow { name: I18n.t("sun"); value: root.d.sunrise + " – " + root.d.sunset }
        Item { width: 1; height: 8 }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Item { width: 1; height: 8 }
        Repeater {
            model: root.d.days.slice(1)
            Item {
                id: day
                required property var modelData
                width: all.width
                height: 26
                Label { height: 26; text: I18n.days[day.modelData.day]; color: Theme.muted }
                Icon { x: 52; anchors.verticalCenter: parent.verticalCenter; name: Weather.sky(day.modelData.code, false).icon }
                Label { x: 84; width: 48; height: 26; horizontalAlignment: Text.AlignRight; text: day.modelData.rain + "%"; color: Theme.faint }
                Label { anchors { right: parent.right; rightMargin: 48 } height: 26; text: day.modelData.min + "°"; color: Theme.faint }
                Label { anchors.right: parent.right; height: 26; text: day.modelData.max + "°" }
            }
        }
    }
}
