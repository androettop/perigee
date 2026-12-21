import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// The window keeps its size; clicks outside the cards pass through.
PanelWindow {
    id: root
    readonly property bool focused: Hyprland.focusedMonitor?.name === screen?.name

    visible: focused && (Notifications.toasts.length > 0 || leaving.running)
    anchors { top: true; right: true }
    margins { top: 10; right: 10 }
    implicitWidth: 400
    implicitHeight: 700
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-toasts"
    mask: Region { width: entries.width; height: Math.min(entries.contentHeight, root.height) }

    NotificationList {
        id: entries
        anchors.fill: parent
        interactive: false
        floating: true
        spacing: 8
        notifications: root.focused ? Notifications.toasts : []
        onCountChanged: leaving.restart()
        HoverHandler { onHoveredChanged: Notifications.hovering = hovered }
    }
    Timer { id: leaving; interval: 600 } // time for the last one to animate out
}
