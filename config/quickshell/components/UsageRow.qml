import QtQuick
import qs.services

Item {
    id: root
    property string name
    property real usage
    property string note
    property bool alert: usage > 85
    property color alertColor: Theme.highlight
    height: 26
    Label { width: 64; height: 26; text: root.name; color: Theme.muted }
    Rectangle {
        x: 68; y: 11
        width: 80
        height: 4
        color: Theme.track
        Rectangle {
            width: 80 * Math.min(100, root.usage) / 100
            height: 4
            color: root.alert ? root.alertColor : Theme.ink
        }
    }
    Label { x: 160; width: 44; height: 26; horizontalAlignment: Text.AlignRight; text: Math.round(root.usage) + "%" }
    Label { x: 208; width: 78; height: 26; horizontalAlignment: Text.AlignRight; text: root.note; color: Theme.faint }
}
