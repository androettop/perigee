import QtQuick
import qs.components
import qs.services

Item {
    id: root
    readonly property bool low: SystemUsage.battery <= 15 && !SystemUsage.charging
    implicitWidth: number.x + number.width
    implicitHeight: 13
    Rectangle {
        width: 26
        height: 13
        color: "transparent"
        border { width: 1; color: root.low ? Theme.highlight : Theme.muted }
        Rectangle {
            x: 3; y: 3
            width: Math.max(2, Math.round(20 * SystemUsage.battery / 100))
            height: 7
            color: root.low ? Theme.highlight : Theme.ink
        }
    }
    Rectangle { x: 26; y: 4; width: 2; height: 5; color: root.low ? Theme.highlight : Theme.muted }
    Label {
        id: number
        x: 35
        anchors.verticalCenter: parent.verticalCenter
        text: SystemUsage.battery + "%"
        color: root.low ? Theme.highlight : Theme.ink
    }
}
