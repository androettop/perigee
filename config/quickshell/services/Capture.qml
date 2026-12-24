pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    property bool active: false
    property string action: "photo" // photo, video, text
    property string mode: "region" // region, window, screen
    readonly property var modes: ["region", "window", "screen"]
    property string focused: ""
    property var windows: []
    property bool drawFirst: false // only for the screenshot being taken
    property var editing: null // { screen, area, density } while drawing on a screenshot
    property int number: 0
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/perigee"

    readonly property bool recording: recorder.running
    property int seconds: 0
    property var frame: null // { screen, x, y, w, h } while recording a part of it
    property string video: ""

    function frozen(screen) {
        return `${folder}/screen-${screen}-${number}.ppm`;
    }
    function start(what) {
        if (what === "video" && recording)
            return stop();
        if (active || photo.running)
            return;
        if (what === "color") {
            UiState.close();
            return colorPause.restart();
        }
        action = what;
        mode = "region";
        drawFirst = false;
        focused = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name;
        // Keeps the closing panel out of the picture.
        pending.interval = UiState.panel ? 250 : 1;
        UiState.close();
        pending.restart();
    }
    function cancel() {
        active = false;
        editing = null;
    }
    function nextMode(n) {
        mode = modes[(modes.indexOf(mode) + n + 3) % 3];
    }

    // relative to the screen, in logical pixels
    function confirm(screen, r, density, drawing) {
        if (action === "photo" && drawFirst && !editing) {
            editing = { screen: screen.name, area: r, density };
            return;
        }
        active = false;
        editing = null;
        if (action !== "video") {
            const p = [r.x, r.y, r.width, r.height].map(v => Math.round(v * density));
            crop.size = `${p[2]} x ${p[3]}`;
            crop.reading = action === "text";
            crop.command = crop.reading ? [Quickshell.shellPath("scripts/read-text.sh"), frozen(screen.name), ...p.map(String)] : [Quickshell.shellPath("scripts/screenshot.sh"), frozen(screen.name), ...p.map(String), Settings.saveScreenshots ? "yes" : "no", ...(drawing ? [drawing] : [])];
            crop.running = true;
            return;
        }
        const whole = r.width >= screen.width && r.height >= screen.height;
        // The codec needs even sizes. wf-recorder uses global coordinates.
        const w = Math.floor(r.width / 2) * 2, h = Math.floor(r.height / 2) * 2, x = Math.round(r.x), y = Math.round(r.y);
        const place = whole ? ["-o", screen.name] : ["-g", `${screen.x + x},${screen.y + y} ${w}x${h}`];
        frame = whole ? null : { screen: screen.name, x, y, w, h };
        recorder.command = [Quickshell.shellPath("scripts/record.sh"), Settings.recordAudio, ...place];
        startup.restart();
    }
    function stop() {
        recorder.signal(2);
    }

    // Lets the panel leave the screen first
    Timer {
        id: colorPause
        interval: 250
        onTriggered: Quickshell.execDetached([Quickshell.shellPath("scripts/pick-color.sh"), I18n.t("color"), I18n.t("color copied"), I18n.t("use as accent")])
    }
    Timer {
        id: pending
        onTriggered: {
            root.number++;
            photo.command = ["sh", "-c", 'd=$1 n=$2; shift 2; mkdir -p "$d"; rm -f "$d"/screen-*; for m; do grim -t ppm -o "$m" "$d/screen-$m-$n.ppm" & done; wait; hyprctl clients -j',
                "_", root.folder, String(root.number), ...Quickshell.screens.map(s => s.name)];
            photo.running = true;
        }
    }
    Process {
        id: photo
        stdout: StdioCollector {
            onStreamFinished: {
                const active = Hyprland.monitors.values.map(m => m.activeWorkspace?.id);
                root.windows = JSON.parse(text).filter(c => c.mapped && !c.hidden && active.includes(c.workspace.id))
                    .sort((a, b) => (b.fullscreen > 0) - (a.fullscreen > 0) || b.floating - a.floating || a.focusHistoryID - b.focusHistoryID)
                    .map(c => ({ x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1], title: c.title }));
                root.active = true;
            }
        }
    }
    Process {
        id: crop
        property string size
        property bool reading
        stdout: StdioCollector { id: savedTo }
        onExited: code => {
            if (reading) {
                const t = savedTo.text.trim();
                return UiState.notify(I18n.t("text"), t ? I18n.t("text copied") + ": " + (t.length > 60 ? t.slice(0, 60) + "…" : t) : I18n.t("no text there"));
            }
            if (code !== 0)
                return UiState.notify(I18n.t("screenshot"), I18n.t("the screenshot failed"));
            const place = savedTo.text.trim();
            UiState.notify(I18n.t("screenshot"), place ? I18n.t("saved to") + " " + place : I18n.t("copied") + ", " + size);
        }
    }
    // Lets the selection layer disappear before recording.
    Timer {
        id: startup
        interval: 250
        onTriggered: {
            root.seconds = 0;
            recorder.running = true;
        }
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.seconds++
    }
    Process {
        id: recorder
        stdout: StdioCollector { id: recordedTo }
        onExited: code => {
            root.frame = null;
            const f = recordedTo.text.trim();
            if (code !== 0 || !f)
                return UiState.notify(I18n.t("recording"), I18n.t("the recording failed"));
            Quickshell.execDetached(["sh", "-c", 'f=$1; printf "file://%s\\n" "$f" | wl-copy -t text/uri-list; [ "$(notify-send -a "$2" -A default="$4" -A open="$4" "$3 ${f##*/}")" ] && xdg-open "$f"',
                "_", f, I18n.t("recording"), I18n.t("saved to") + " " + f.split("/").slice(-2, -1)[0] + ":", I18n.t("open")]);
        }
    }
}
