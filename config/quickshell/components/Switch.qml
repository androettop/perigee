import QtQuick
import qs.services

Rectangle {
    id: root
    property bool on
    signal toggled

    implicitWidth: 40
    implicitHeight: 20
    color: "transparent"
    border { width: 1; color: on ? Theme.highlight : Theme.track }
    Rectangle {
        x: root.on ? parent.width - width - 4 : 4
        y: 4
        width: 12; height: 12
        color: root.on ? Theme.highlight : Theme.faint
        Behavior on x { NumberAnimation { duration: 90 } }
    }
    MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
