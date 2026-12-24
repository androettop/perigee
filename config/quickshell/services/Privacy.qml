pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

// Which programs are using the microphone, the camera or the screen right now.
Singleton {
    id: root

    readonly property var kinds: ["microphone", "camera", "screen"]
    // Each program is { name, id }, where the id helps to find its window
    readonly property var streams: nodes.filter(n => kind(n) === "Stream/Input/Audio" && n.properties["stream.capture.sink"] !== "true" && n.properties["stream.monitor"] !== "true")
    readonly property var cameraViewers: viewers.filter(n => !sharing || comesFrom(n, false))
    readonly property var microphone: programs(streams)
    readonly property var camera: unique([...direct.map(d => program(d[0], d[0])), ...programs(cameraViewers)])
    readonly property bool sharing: nodes.some(isScreen)
    readonly property var screen: {
        const l = sharing ? programs(viewers.filter(n => comesFrom(n, true))) : [];
        return l.length || !sharing ? l : [{ name: I18n.t("an application"), id: "" }];
    }
    readonly property bool active: Settings.showPrivacy && microphone.length + camera.length + screen.length > 0

    // What they use
    readonly property PwNode input: streams.map(sourceOf).find(n => n) ?? Audio.input
    // The microphone may be muted, or what the programs get from it. The system remembers the second for each program.
    readonly property var heard: streams.filter(n => n.audio)
    readonly property bool muted: (input?.audio?.muted ?? false) || (heard.length > 0 && heard.every(n => n.audio.muted))
    function toggleMute() {
        // Quickshell cannot mute a virtual microphone, like those of the noise filters
        const mute = !muted, all = [input, ...heard].filter(n => n?.audio);
        (!mute ? all : input?.audio ? [input] : heard).forEach(n => n.audio.muted = mute);
    }
    readonly property string cameraName: (direct[0]?.[1] ?? sourceOf(cameraViewers[0])?.description ?? "").replace(/: .*| \(V4L2\)$/, "")
    property var shared: null // the screen or window being shared: { source, name }
    onSharingChanged: shared = null

    // When each one started, for those in use
    property var since: ({})
    readonly property string inUse: kinds.filter(k => root[k].length).join()
    onInUseChanged: {
        const s = {};
        for (const k of inUse.split(",").filter(k => k))
            s[k] = since[k] ?? Date.now();
        since = s;
    }

    property var direct: [] // programs that open the camera by themselves: [name, camera]
    readonly property var nodes: Pipewire.nodes.values.filter(n => /^(Stream\/Input\/(Audio|Video)|Video\/Source)$/.test(kind(n)))
    readonly property var viewers: nodes.filter(n => kind(n) === "Stream/Input/Video")

    function kind(n) {
        return n?.properties?.["media.class"] ?? "";
    }
    // The desktop portal shares the screen as if it were a camera
    function isScreen(n) {
        return kind(n) === "Video/Source" && /^xdg-desktop-portal|^xdph|screen/i.test(n.name);
    }
    function comesFrom(viewer, screen) {
        return Pipewire.linkGroups.values.some(l => l.target?.id === viewer.id && isScreen(l.source) === screen);
    }
    // "firefox" is Firefox
    function title(name) {
        return DesktopEntries.heuristicLookup(name)?.name ?? name;
    }
    function program(name, id) {
        return { name: title(name), id: id ?? "" };
    }
    function programs(list) {
        return unique(list.map(n => program(n.properties["application.name"] || n.properties["application.process.binary"] || n.description || n.name, n.properties["application.process.binary"])).filter(p => p.name));
    }
    function unique(list) {
        return list.filter((p, i) => list.findIndex(o => o.name === p.name) === i);
    }
    function sourceOf(stream) {
        return stream ? Pipewire.linkGroups.values.find(l => l.target?.id === stream.id)?.source : undefined;
    }
    function windowOf(p) {
        return p ? ToplevelManager.toplevels.values.find(t => t.appId && (title(t.appId) === p.name || [p.name, p.id].some(n => n.toLowerCase() === t.appId.toLowerCase()))) ?? null : null;
    }

    // Hyprland says what is captured every time a frame is. The first one after sharing starts is the shared one:
    // later there are others, like the previews of this interface.
    Connections {
        target: Hyprland
        enabled: root.sharing && !root.shared && UiState.panel !== "windows"
        function onRawEvent(event) {
            const [, on, what, name] = event.name === "screencastv2" ? event.data.match(/^(\d),(\w+),(.*)$/) ?? [] : [];
            if (on !== "1")
                return;
            const source = what === "window" ? ToplevelManager.toplevels.values.find(t => t.title === name) : Quickshell.screens.find(s => s.name === name);
            if (source)
                root.shared = { source, name };
        }
    }
    PwObjectTracker { objects: [...Pipewire.nodes.values, ...Pipewire.linkGroups.values] }
    Process {
        running: Settings.showPrivacy
        command: [Quickshell.shellPath("scripts/camera.sh")]
        onRunningChanged: if (!running) root.direct = []
        stdout: SplitParser {
            onRead: line => {
                if (line !== root.direct.map(d => d.join("\t")).join("|"))
                    root.direct = line ? line.split("|").map(d => d.split("\t")) : [];
            }
        }
    }
}
