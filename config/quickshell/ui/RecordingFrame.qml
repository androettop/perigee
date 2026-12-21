import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Drawn outside the recorded area, and transparent to clicks.
PanelWindow {
    id: root
    readonly property var frame: Capture.frame
    visible: !!frame && frame.screen === screen?.name && Capture.recording
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-frame"
    Rectangle {
        visible: !!root.frame
        x: (root.frame?.x ?? 0) - 3
        y: (root.frame?.y ?? 0) - 3
        width: (root.frame?.w ?? 0) + 6
        height: (root.frame?.h ?? 0) + 6
        color: "transparent"
        border { width: 2; color: Theme.highlight }
    }
}
