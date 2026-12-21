import QtQuick
import qs.components
import qs.services

Item {
    id: root
    property string name
    default property alias control: slot.data
    width: parent.width
    height: Math.max(34, slot.childrenRect.height)
    Label { width: slot.x - 12; height: 34; text: root.name; color: Theme.muted }
    Item { id: slot; x: 210; width: parent.width - x; height: childrenRect.height }
}
