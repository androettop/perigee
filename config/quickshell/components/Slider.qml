import QtQuick
import qs.services

Item {
    id: root
    property real value: 0
    property real min: 0
    property real max: 100
    property bool handle: true
    property bool off: false
    readonly property color tone: off ? Theme.faint : Theme.ink
    readonly property real fraction: Math.max(0, Math.min(1, (value - min) / (max - min)))
    signal moved(real v)

    implicitHeight: 24

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        color: Theme.track
        Rectangle { width: parent.width * root.fraction; height: 4; color: root.tone }
    }
    Rectangle {
        visible: root.handle
        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width - width) * root.fraction
        width: 8
        height: 16
        color: root.tone
    }
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function go(x) {
            root.moved(root.min + (root.max - root.min) * Math.max(0, Math.min(1, x / width)));
        }
        onPressed: e => go(e.x)
        onPositionChanged: e => go(e.x)
        onWheel: e => root.moved(Math.max(root.min, Math.min(root.max,
            root.value + (root.max - root.min) * (e.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
