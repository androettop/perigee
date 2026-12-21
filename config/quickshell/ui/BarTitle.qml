import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.components
import qs.services

Item {
    id: root
    property ShellScreen screen
    readonly property var msg: UiState.message
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    // Hyprland loses track of the active window after a panel closes; Wayland does not.
    readonly property Toplevel window: ToplevelManager.activeToplevel
    readonly property bool hasWindow: !!window?.activated && window.screens.includes(screen)
    readonly property MprisPlayer music: Music.playing ? Music.current : null

    function minutes(s) {
        return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0");
    }

    Row {
        visible: root.msg?.kind === "notice"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 17
        Label { id: appName; text: root.msg?.app ?? ""; color: Theme.highlight; font.bold: true }
        Label { width: Math.min(implicitWidth, root.width - appName.width - 17); text: root.msg?.text ?? "" }
    }

    Label {
        visible: !root.msg && root.hasWindow
        anchors.fill: parent
        text: root.window?.title ?? ""
        color: Theme.muted
    }

    Row {
        visible: !root.msg && !root.hasWindow && !!root.music
        anchors.verticalCenter: parent.verticalCenter
        spacing: 17
        Label { text: root.music?.trackArtist ?? ""; visible: text !== "" }
        Label { text: root.music?.trackTitle ?? ""; width: Math.min(implicitWidth, 420) }
        Label {
            visible: root.music?.lengthSupported ?? false
            text: root.music ? root.minutes(root.music.position) + " / " + root.minutes(root.music.length) : ""
            color: Theme.faint
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: !root.hasWindow && !!root.music
        onTriggered: root.music.positionChanged()
    }
}
