import QtQuick
import Quickshell
import qs.services

Button {
    id: root
    property Component detail
    property int detailWidth: 316
    readonly property bool open: window.visible

    implicitHeight: Theme.barHeight
    active: open
    onHoveredChanged: hovered ? openTimer.restart() : openTimer.stop()

    function close() {
        openTimer.stop();
        window.visible = false;
        content.active = false;
    }

    Timer {
        id: openTimer
        interval: 120
        onTriggered: {
            content.active = true; // before showing, so its height is known
            window.visible = true;
        }
    }
    Timer {
        interval: 200
        running: window.visible && !root.hovered && !hover.hovered
        onTriggered: root.close()
    }

    PopupWindow {
        id: window
        anchor { item: root; edges: Edges.Bottom | Edges.Right; gravity: Edges.Bottom | Edges.Left }
        implicitWidth: root.detailWidth
        implicitHeight: content.height + 21
        color: Theme.base

        Item {
            anchors.fill: parent
            HoverHandler { id: hover }
            transform: SlideIn { shown: window.visible; dy: -6 }
            Rectangle { width: 1; height: parent.height; color: Theme.line }
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
            Loader {
                id: content
                active: false
                x: 15; y: 10
                width: parent.width - 30
                sourceComponent: root.detail
            }
        }
    }
}
