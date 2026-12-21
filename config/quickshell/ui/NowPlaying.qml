import QtQuick
import qs.components
import qs.services

Item {
    id: root
    readonly property var player: Music.current
    readonly property bool hasCover: cover.status === Image.Ready
    visible: !!player
    height: 84

    component IconButton: Button {
        property alias icon: glyph.name
        width: 34; height: 34
        opacity: enabled ? 1 : 0.35
        Icon { id: glyph; anchors.centerIn: parent }
    }

    Rectangle {
        x: 18; y: 15
        width: 54; height: 54
        color: Theme.track
        Icon { visible: !root.hasCover; anchors.centerIn: parent; name: "note"; color: Theme.muted }
        Image {
            id: cover
            anchors.fill: parent
            asynchronous: true
            sourceSize: Qt.size(108, 108)
            fillMode: Image.PreserveAspectCrop
            source: root.player?.trackArtUrl ?? ""
        }
    }
    Label { id: title; x: 86; y: 17; width: controls.x - x - 8; height: 25; text: root.player?.trackTitle ?? "" }
    Label { x: 86; y: 42; width: title.width; height: 25; text: root.player?.trackArtist || root.player?.identity || ""; color: Theme.muted }
    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 9 }
        y: 25
        IconButton { icon: "previous"; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
        IconButton { icon: Music.playing ? "pause" : "play"; enabled: root.player?.canTogglePlaying ?? false; onClicked: root.player.togglePlaying() }
        IconButton { icon: "next"; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.track }
    Rectangle {
        visible: (root.player?.lengthSupported ?? false) && (root.player?.positionSupported ?? false) && root.player.length > 0
        anchors.bottom: parent.bottom
        width: visible ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
        height: 1
        color: Theme.highlight
    }
    Timer { // MPRIS does not notify position changes
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && Music.playing && UiState.panel === "notifications"
        onTriggered: root.player.positionChanged()
    }
}
