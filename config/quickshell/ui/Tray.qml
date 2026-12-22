import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.components
import qs.services

Row {
    id: root
    spacing: 2

    Repeater {
        model: SystemTray.items
        Button {
            id: item
            required property SystemTrayItem modelData
            width: 28
            height: Theme.barHeight
            active: menu.visible
            buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: e => {
                if (e.button === Qt.MiddleButton)
                    modelData.secondaryActivate();
                else if (modelData.hasMenu && (e.button === Qt.RightButton || modelData.onlyMenu))
                    menu.visible = !menu.visible;
                else
                    modelData.activate();
            }
            takesWheel: true
            onWheel: d => modelData.scroll(d, false)

            AppIcon { anchors.centerIn: parent; app: item.modelData.id + " " + item.modelData.title; image: item.modelData.icon; original: true; colored: true }
            Rectangle {
                visible: item.modelData.status === Status.NeedsAttention
                    || Notifications.hasUnseen(item.modelData.id, item.modelData.title)
                x: 18; y: 6; width: 8; height: 8; radius: 4
                color: Theme.highlight
            }
            TrayMenu { id: menu; item: item; menuRoot: item.modelData.menu }
        }
    }
}
