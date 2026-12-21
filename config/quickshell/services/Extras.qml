pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Extras are folders in ~/.config/quickshell/extras, each with an Extra.qml (see AGENTS.md).
Singleton {
    id: root

    readonly property string folder: Quickshell.shellPath("extras")
    property var loaded: []
    readonly property var bar: loaded.filter(e => e.bar)
    readonly property var settings: loaded.filter(e => e.settings)

    Process {
        running: true
        command: ["sh", "-c", 'for f in "$1"/*/Extra.qml; do [ -e "$f" ] && echo "$f"; done', "_", root.folder]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = [];
                for (const file of text.split("\n").filter(f => f)) {
                    const c = Qt.createComponent("file://" + file);
                    const e = c.status === Component.Ready ? c.createObject(root, { name: file.split("/").slice(-2)[0] }) : null;
                    if (e)
                        l.push(e);
                    else
                        console.warn("extra not loaded:", file, c.errorString());
                }
                root.loaded = l;
            }
        }
    }
}
