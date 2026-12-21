import QtQuick
import qs.services

Row {
    id: root
    property var values: []
    spacing: 3
    Repeater {
        model: root.values.length
        Rectangle {
            id: track
            required property int index
            readonly property real usage: root.values[index] ?? 0
            width: 6
            height: 16
            color: Theme.track
            Rectangle {
                anchors.bottom: parent.bottom
                width: 6
                height: Math.max(2, Math.round(Math.min(100, track.usage) * 0.16))
                color: track.usage > 85 ? Theme.highlight : Theme.ink
            }
        }
    }
}
