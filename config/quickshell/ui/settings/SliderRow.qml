import QtQuick
import qs.components
import qs.services

SettingRow {
    id: root
    property real value
    property real min: 0
    property real max: 1
    property real step: 0.01
    property string text: String(value)
    signal moved(real v)
    Item {
        width: parent.width
        height: 34
        Slider {
            y: 5
            width: parent.width - 80
            min: root.min
            max: root.max
            value: root.value
            onMoved: v => root.moved(Math.round(Math.round(v / root.step) * root.step * 100) / 100)
        }
        Label { anchors.right: parent.right; height: 34; text: root.text }
    }
}
