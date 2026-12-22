import QtQuick
import qs.services

Rectangle {
    id: root
    property bool active: false
    property alias hovered: area.containsMouse
    property alias buttons: area.acceptedButtons
    property bool takesWheel: false // otherwise it goes to whatever is behind
    signal clicked(var event)
    signal wheel(real delta)

    color: active || hovered ? Theme.selection : "transparent"
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: e => root.clicked(e)
        onWheel: e => {
            root.wheel(e.angleDelta.y);
            e.accepted = root.takesWheel;
        }
    }
}
