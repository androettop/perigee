pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// System language and keyboard, changed through localectl.
Singleton {
    id: root

    // From /etc/locale.conf: the session's own value is stale until the next login.
    readonly property string language: /^\s*LANG="?([^"\s]+)/m.exec(file.content)?.[1] ?? Quickshell.env("LANG") ?? ""
    property var languages: []  // [{ value: "es_AR.UTF-8", name }]
    property var keyboards: [] // [{ layout, variant, name }]
    property string consoleKeyboard: ""
    property string busy: "" // "", language, keyboard
    property string failed: ""
    property bool changed: false // apps have not picked up the new language yet

    function load() {
        if (!languages.length)
            languageList.running = true;
        keyboardList.running = true;
        status.running = true;
    }
    function languageName(code) {
        const l = Qt.locale(code.split(".")[0]), n = l.nativeLanguageName;
        return l.name === "C" || !n ? code : n[0].toUpperCase() + n.slice(1) + (l.nativeTerritoryName ? " (" + l.nativeTerritoryName + ")" : "");
    }
    function setLanguage(v) {
        if (v !== language)
            run("language", ["localectl", "set-locale", "LANG=" + v]);
    }
    function setKeyboard(layout, variant) {
        run("keyboard", ["localectl", "set-x11-keymap", layout, "", variant]);
    }
    function run(what, command) {
        if (busy)
            return;
        busy = what;
        failed = "";
        change.command = command;
        change.running = true;
    }

    FileView {
        id: file
        property string content: ""
        path: "/etc/locale.conf"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: content = text()
    }
    Process {
        id: change
        onExited: code => {
            if (code !== 0)
                root.failed = root.busy;
            else if (root.busy === "language")
                root.changed = true;
            root.busy = "";
            file.reload();
            status.running = true;
        }
    }
    Process {
        id: status
        command: ["localectl", "status"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                const field = c => (new RegExp(c + ": (.+)").exec(text)?.[1] ?? "").replace("(unset)", "");
                const v = field("X11 Variant");
                root.consoleKeyboard = field("X11 Layout") ? field("X11 Layout") + ":" + v : field("VC Keymap");
            }
        }
    }
    Process {
        id: languageList
        command: ["awk", "$2 == \"UTF-8\" || /\\/UTF-8/ { sub(/[ \\/].*/, \"\"); if (!/@/ && /_/) print }", "/usr/share/i18n/SUPPORTED"]
        stdout: StdioCollector {
            onStreamFinished: root.languages = text.trim().split("\n").filter(c => c)
                .map(c => ({ value: c, name: root.languageName(c) }))
                .sort((a, b) => a.name.localeCompare(b.name))
        }
    }
    Process {
        id: keyboardList
        command: [Quickshell.shellPath("scripts/keyboards.sh"), I18n.code]
        stdout: StdioCollector {
            onStreamFinished: root.keyboards = text.trim().split("\n").map(r => r.split("\t")).filter(p => p.length === 3)
                .map(p => ({ layout: p[0], variant: p[1], name: p[2] })).sort((a, b) => a.name.localeCompare(b.name))
        }
    }
}
