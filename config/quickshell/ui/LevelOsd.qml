import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    required property string monitor
    readonly property var level: UiState.level // kept after hiding, so it can fade out
    visible: UiState.showingLevel && Hyprland.focusedMonitor?.name === monitor
    anchors.bottom: true
    margins.bottom: 72
    implicitWidth: 340
    implicitHeight: 52
    exclusiveZone: 0
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-osd"

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border { width: 1; color: Theme.line }
        transform: SlideIn { shown: root.visible; dy: 10 }
        Icon {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            name: root.level?.name === "brightness" ? "sun" : root.level?.name === "microphone" ? "microphone" : root.level?.value ? "speaker" : "muted"
            color: root.level?.value ? Theme.ink : Theme.faint
        }
        Rectangle {
            x: 50; anchors.verticalCenter: parent.verticalCenter
            width: 218; height: 4
            color: Theme.track
            Rectangle {
                width: parent.width * Math.min(1, (root.level?.value ?? 0) / 100); height: 4
                color: Theme.ink
                Behavior on width { enabled: Settings.animations; NumberAnimation { duration: 90 } }
            }
        }
        Label { anchors { right: parent.right; rightMargin: 18 } height: parent.height; text: root.level?.text ?? "" }
    }
}
