import QtQuick
import qs.services

Row {
    id: root
    property var keys: []
    spacing: 22
    Repeater {
        model: root.keys
        Row {
            required property var modelData
            spacing: 8
            Label { text: I18n.t(modelData[0]) }
            Label { text: I18n.t(modelData[1]); color: Theme.faint }
        }
    }
}
