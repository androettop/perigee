import QtQuick
import qs.services

Row {
    id: root
    property var options: []
    property var value
    signal chosen(var value)
    spacing: -1
    Repeater {
        model: root.options
        Button {
            id: choice
            required property var modelData
            readonly property bool selected: modelData.value === root.value
            width: label.implicitWidth + 26
            height: 34
            z: selected ? 1 : 0
            border { width: 1; color: selected ? Theme.highlight : Theme.line }
            onClicked: root.chosen(modelData.value)
            Label { id: label; anchors.centerIn: parent; text: choice.modelData.name; color: choice.selected ? Theme.ink : Theme.muted }
        }
    }
}
