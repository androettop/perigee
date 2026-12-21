import QtQuick
import Quickshell
import qs.services

ListView {
    id: root
    property var notifications: []
    property bool floating: false
    readonly property int duration: Settings.animations ? 180 : 0

    boundsBehavior: Flickable.StopAtBounds
    model: ScriptModel { values: root.notifications }
    delegate: NotificationCard { width: ListView.view.width; floating: root.floating }

    add: Transition {
        SequentialAnimation {
            PropertyAction { property: "opacity"; value: 0 }
            PauseAnimation { duration: root.count > 1 ? root.duration * 0.6 : 0 } // the others move first
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 1; duration: root.duration }
                NumberAnimation { property: "x"; from: root.floating ? 28 : 0; to: 0; duration: root.duration; easing.type: Easing.OutCubic }
            }
        }
    }
    addDisplaced: Transition {
        NumberAnimation { property: "y"; duration: root.duration; easing.type: Easing.OutCubic }
        NumberAnimation { property: "opacity"; to: 1; duration: root.duration }
        NumberAnimation { property: "x"; to: 0; duration: root.duration }
    }
    remove: Transition {
        NumberAnimation { property: "x"; to: root.width * 0.6; duration: root.duration; easing.type: Easing.InCubic }
        NumberAnimation { property: "opacity"; to: 0; duration: root.duration }
    }
    displaced: Transition {
        SequentialAnimation {
            PauseAnimation { duration: root.duration / 2 }
            NumberAnimation { property: "y"; duration: root.duration; easing.type: Easing.OutCubic }
        }
        NumberAnimation { properties: "opacity"; to: 1; duration: root.duration } // in case it interrupts an entrance
        NumberAnimation { properties: "x"; to: 0; duration: root.duration }
    }
}
