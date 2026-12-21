import QtQuick
import qs.services

Translate {
    id: root
    property bool shown
    property real dx: 0
    property real dy: 0
    property var move: ParallelAnimation {
        NumberAnimation { target: root; property: "x"; to: 0; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "y"; to: 0; duration: 180; easing.type: Easing.OutCubic }
    }
    onShownChanged: {
        if (!shown || !Settings.animations)
            return;
        x = dx;
        y = dy;
        move.restart();
    }
}
