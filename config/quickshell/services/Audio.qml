pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode output: Pipewire.defaultAudioSink
    readonly property PwNode input: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var inputs: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    // One entry per application, even if it opens several streams.
    readonly property var apps: {
        const g = {};
        for (const n of Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.isSink)) {
            const k = n.properties["application.name"] || n.description || n.name;
            g[k] = g[k] ?? { name: k, nodes: [] };
            g[k].nodes.push(n);
        }
        return Object.values(g).sort((a, b) => a.name.localeCompare(b.name));
    }
    readonly property int volume: level(output)
    readonly property int microphone: level(input)
    property bool ready: false

    function level(n) {
        return !n?.audio || n.audio.muted ? 0 : Math.round(n.audio.volume * 100);
    }
    function set(n, v) {
        if (!n?.audio)
            return;
        n.audio.muted = v <= 0;
        if (v > 0)
            n.audio.volume = v / 100;
    }
    function move(n, step) {
        if (!n?.audio || (n.audio.muted && step < 0))
            return;
        const v = Math.round(n.audio.volume * 100);
        set(n, Math.max(0, Math.min(Math.max(100, v), v + step)));
    }
    function toggleMute(n) {
        if (n?.audio)
            n.audio.muted = !n.audio.muted;
    }
    function chooseOutput(n) {
        Pipewire.preferredDefaultAudioSink = n;
    }
    function chooseInput(n) {
        Pipewire.preferredDefaultAudioSource = n;
    }
    function name(n) {
        return n ? n.nickname || n.description || n.name : I18n.t("none");
    }

    onVolumeChanged: if (ready) UiState.showLevel("volume", volume, volume ? String(volume) : I18n.t("muted"))
    onMicrophoneChanged: if (ready) UiState.showLevel("microphone", microphone, microphone ? String(microphone) : I18n.t("muted"))
    // Switching devices changes the volume, but nobody touched it.
    onOutputChanged: settle()
    onInputChanged: settle()
    function settle() {
        ready = false;
        pending.restart();
    }

    Timer {
        id: pending
        interval: 1000
        running: true
        onTriggered: root.ready = true
    }
    PwObjectTracker {
        objects: [...root.outputs, ...root.inputs, ...Pipewire.nodes.values.filter(n => n.isStream && n.isSink)]
    }
}
