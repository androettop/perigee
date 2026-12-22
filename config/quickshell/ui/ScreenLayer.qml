import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

Scope {
    id: root
    required property ShellScreen modelData
    readonly property string panel: UiState.monitor === modelData?.name ? UiState.panel : ""

    Wallpaper { screen: root.modelData }
    Bar { screen: root.modelData; panel: root.panel }
    Launcher { screen: root.modelData; visible: ["open", "clipboard", "emoji", "help", "commands", "exit"].includes(root.panel) }
    ThemePanel { screen: root.modelData; visible: root.panel === "theme" }
    SidePanel { screen: root.modelData; visible: root.panel === "notifications" }
    SessionScreen { screen: root.modelData; visible: UiState.panel === "session"; main: root.panel === "session" }

    WindowSwitcher { screen: root.modelData; visible: root.panel === "windows" && Switcher.shown && Switcher.windows.length > 0 }

    LevelOsd { screen: root.modelData; monitor: root.modelData.name }
    Toasts { screen: root.modelData }
    CaptureOverlay { screen: root.modelData }
    RecordingFrame { screen: root.modelData }

    // A click outside closes whatever is open, on any screen.
    PanelWindow {
        screen: root.modelData
        visible: UiState.panel !== ""
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "perigee-outside"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: UiState.close()
        }
    }
}
