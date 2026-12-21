pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    property var last: null
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle)
    readonly property var current: players.find(p => p.isPlaying) ?? (players.includes(last) ? last : players[0] ?? null)
    onCurrentChanged: if (current?.isPlaying) last = current
    readonly property bool playing: current?.isPlaying ?? false
    onPlayingChanged: if (playing) last = current
}
