import QtQuick
import qs.services

Item {
    id: root
    property string name
    property string value
    visible: value !== ""
    width: parent.width
    height: 26
    Label { height: 26; text: root.name; color: Theme.muted }
    Label { anchors.right: parent.right; height: 26; text: root.value }
}
