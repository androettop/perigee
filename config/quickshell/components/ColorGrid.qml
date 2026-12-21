import QtQuick
import qs.services

// A palette as a grid of swatches; dragging across it picks as it goes.
Item {
    id: root
    property var colors: Theme.palette
    property string selected
    signal picked(string color)

    width: 360
    height: 60
    Repeater {
        model: root.colors
        Rectangle {
            id: cell
            required property string modelData
            required property int index
            readonly property bool selected: root.selected === modelData
            x: index % 24 * 15
            y: Math.floor(index / 24) * 15
            width: 14; height: 14
            color: modelData
            Rectangle {
                visible: cell.selected || area.hovered === cell.index
                anchors { fill: parent; margins: cell.selected ? 3 : 5 }
                color: Theme.base
            }
        }
    }
    MouseArea {
        id: area
        property int hovered: -1
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function track(e) {
            const x = Math.max(0, Math.min(23, Math.floor(e.x / 15))), y = Math.max(0, Math.min(3, Math.floor(e.y / 15)));
            hovered = y * 24 + x;
            if (pressed)
                root.picked(root.colors[hovered]);
        }
        onPressed: e => track(e)
        onPositionChanged: e => track(e)
        onExited: hovered = -1
    }
}
