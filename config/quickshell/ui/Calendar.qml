import QtQuick
import qs.components
import qs.services

// Always six weeks, so its height never changes.
Item {
    id: root
    property int offset: 0
    readonly property var today: Clocks.today
    // All in UTC, to stay clear of daylight saving time.
    readonly property var first: new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth() + offset, 1))
    readonly property int gap: (first.getUTCDay() + 6) % 7
    readonly property int cell: Math.floor((width - 36) / 7)

    height: 48 + 24 + 6 * 30 + 12

    MouseArea {
        property real rest: 0
        anchors.fill: parent
        onWheel: e => {
            rest += e.angleDelta.y;
            const n = Math.trunc(rest / 120);
            rest -= n * 120;
            root.offset -= n;
        }
    }
    Label {
        x: 18
        height: 48
        text: I18n.longMonths[root.first.getUTCMonth()] + " " + root.first.getUTCFullYear()
        font.bold: true
    }
    Row {
        anchors { right: parent.right; rightMargin: 10 }
        y: 8
        Button {
            visible: root.offset !== 0
            width: todayLabel.implicitWidth + 20; height: 32
            onClicked: root.offset = 0
            Label { id: todayLabel; anchors.centerIn: parent; text: I18n.t("today"); color: Theme.muted }
        }
        Repeater {
            model: ["left", "right"]
            Button {
                required property string modelData
                required property int index
                width: 32; height: 32
                onClicked: root.offset += index ? 1 : -1
                Icon { anchors.centerIn: parent; name: parent.modelData }
            }
        }
    }
    Row {
        x: 18; y: 48
        Repeater {
            model: 7
            Label {
                required property int index
                width: root.cell; height: 24
                horizontalAlignment: Text.AlignHCenter
                text: I18n.days[(index + 1) % 7]
                color: Theme.faint
            }
        }
    }
    Grid {
        x: 18; y: 72
        columns: 7
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property var date: new Date(root.first.getTime() + (index - root.gap) * 86400000)
                readonly property bool isToday: date.getTime() === root.today.getTime()
                readonly property bool inMonth: date.getUTCMonth() === root.first.getUTCMonth()
                width: root.cell; height: 30
                Rectangle { visible: day.isToday; anchors.centerIn: parent; width: 32; height: 24; color: Theme.highlight }
                Label {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: day.date.getUTCDate()
                    font.bold: day.isToday
                    color: day.isToday ? Theme.base : !day.inMonth ? Theme.line : day.index % 7 > 4 ? Theme.faint : Theme.ink
                }
            }
        }
    }
}
