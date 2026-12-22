pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Alt+Tab
Singleton {
    id: root

    property var windows: [] // last used first: { title, app, workspace, width, height, address, source }
    property int steps: 1 // may be out of range, and may count before the list arrives
    readonly property int index: windows.length ? (steps % windows.length + windows.length) % windows.length : 0
    readonly property bool active: UiState.panel === "windows"
    property bool shown: false // a quick Alt+Tab never shows it
    property bool chosen: false // Alt was released before the list arrived

    function move(n) {
        if (active) {
            steps += n;
        } else {
            UiState.open("windows");
            steps = n;
        }
    }
    function choose(i) {
        if (!active)
            return;
        if (!windows.length) {
            chosen = true;
            return;
        }
        focusing.address = windows[i ?? index].address;
        UiState.close();
        focusing.restart();
    }

    onActiveChanged: {
        shown = chosen = false;
        steps = 1;
        if (active) {
            windows = [];
            clients.running = true;
            delay.restart();
        }
    }

    Timer {
        id: delay
        interval: 120
        onTriggered: root.shown = root.active
    }
    // When a layer lets go of the keyboard, Hyprland focuses the previous window. This goes after that.
    Timer {
        id: focusing
        property string address
        interval: 80
        onTriggered: Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ window = "address:${address}" })`])
    }
    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.active)
                    return;
                root.windows = JSON.parse(text).filter(c => c.mapped && !c.hidden).sort((a, b) => a.focusHistoryID - b.focusHistoryID)
                    .map(c => ({
                        title: c.title || c.class, app: c.class, address: c.address,
                        workspace: c.workspace.id > 0 && c.workspace.id < 100 ? String(c.workspace.id) : "",
                        width: c.size[0], height: c.size[1],
                        source: Hyprland.toplevels.values.find(t => "0x" + t.address === c.address)?.wayland ?? null
                    }));
                if (!root.windows.length)
                    UiState.close();
                else if (root.chosen)
                    root.choose();
            }
        }
    }
}
