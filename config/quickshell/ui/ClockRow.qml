import QtQuick
import qs.components
import qs.services

Row {
    id: root
    property bool withDate: true
    spacing: 18
    Label {
        visible: root.withDate && Clocks.sameDay
        rightPadding: 4
        text: Clocks.entries.length ? Clocks.entries[0].day + " " + Clocks.entries[0].month : ""
        color: Theme.muted
    }
    Repeater {
        model: Clocks.entries
        Row {
            id: clock
            required property var modelData
            spacing: 8
            Flag { anchors.verticalCenter: parent.verticalCenter; country: clock.modelData.flag }
            Label { text: clock.modelData.time; font.bold: true }
            Label { visible: root.withDate && !Clocks.sameDay; text: clock.modelData.day; color: Theme.muted }
        }
    }
}
