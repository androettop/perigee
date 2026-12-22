pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string text: ""
    property int index: 0
    property var clips: []
    property var launches: ({})
    property var shortcuts: []
    readonly property bool inClipboard: UiState.panel === "clipboard"
    readonly property bool inCommands: UiState.panel === "commands"
    readonly property bool inExit: UiState.panel === "exit"
    readonly property var exits: [["lock", "lock", "lock"], ["suspend", "suspend", "pause"], ["exit", "log out", "door"], ["reboot", "reboot", "restart"], ["poweroff", "power off", "power"]]
        .map(s => ({ name: I18n.t(s[1]), icon: s[2], run: () => Session.run(s[0]) }))
    readonly property bool inHelp: UiState.panel === "help"
    readonly property var results: inClipboard ? searchClips(normalized(text))
        : UiState.panel === "open" ? searchApps(normalized(text))
        : inHelp ? shortcuts.filter(a => normalized(a.name + " " + a.detail).includes(normalized(text)))
        : inExit ? exits.filter(s => normalized(s.name).includes(normalized(text)))
        : inCommands ? searchCommands(normalized(text)) : []
    readonly property var current: results[index] ?? null

    readonly property var commands: [
        { short: "o", name: "open", detail: I18n.t("open an application"), run: () => UiState.open("open", UiState.monitor) },
        { short: "p", name: "clipboard", alias: "paste", detail: I18n.t("what you copied last"), run: () => UiState.open("clipboard", UiState.monitor) },
        { short: "t", name: "theme", detail: I18n.t("accent, wallpaper and windows"), run: () => UiState.open("theme", UiState.monitor) },
        { short: "n", name: "notifications", detail: I18n.t("notifications and controls"), run: () => UiState.open("notifications", UiState.monitor) },
        { short: "s", name: "screenshot", detail: I18n.t("take a screenshot"), run: () => Capture.start("photo") },
        { short: "r", name: "record", detail: I18n.t("record the screen"), run: () => Capture.start("video") },
        { short: "set", name: "settings", detail: I18n.t("settings"), run: () => UiState.openSettings() },
        { short: "h", name: "help", detail: I18n.t("keyboard shortcuts"), run: () => UiState.open("help", UiState.monitor) },
        { short: "l", name: "lock", detail: I18n.t("lock"), run: () => Session.run("lock") },
        { short: "x", name: "power", detail: I18n.t("lock, suspend or power off"), run: () => UiState.open("exit", UiState.monitor) },
        { short: "q", name: "quit", detail: I18n.t("close the window"), argv: ["hyprctl", "dispatch", "hl.dsp.window.close()"] },
        { short: "qa", name: "quitall", alias: "logout", detail: I18n.t("log out"), run: () => Session.run("exit") },
        { short: "sus", name: "suspend", detail: I18n.t("suspend"), run: () => Session.run("suspend") },
        { short: "reb", name: "reboot", detail: I18n.t("reboot"), run: () => Session.run("reboot") },
        { short: "off", name: "poweroff", alias: "shutdown", detail: I18n.t("power off"), run: () => Session.run("poweroff") }
    ]

    onTextChanged: index = 0
    Connections {
        target: UiState
        function onPanelChanged() {
            root.text = "";
            root.index = 0;
            if (root.inClipboard)
                history.running = true;
            if (root.inHelp)
                keys.running = true;
        }
    }

    function normalized(s) {
        return (s ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
    }
    function score(name, extra, q) {
        const n = normalized(name), i = n.indexOf(q);
        if (i === 0)
            return 4;
        if (i > 0)
            return /[\s\-_./]/.test(n[i - 1]) ? 3 : 2;
        return normalized(extra).includes(q) ? 1 : 0;
    }
    function searchApps(q) {
        const r = [];
        for (const a of DesktopEntries.applications.values) {
            if (a.noDisplay)
                continue;
            const p = q ? score(a.name, [a.genericName, a.comment, a.id.split(".").pop(), ...a.keywords].join(" "), q) : 1;
            if (p)
                r.push({ name: a.name, detail: a.genericName || a.comment, app: a, points: p, usage: launches[a.id] ?? 0 });
        }
        if (q)
            for (const c of commands)
                if (!["o", "q"].includes(c.short) && [c.name, c.alias ?? ""].some(n => n.startsWith(q)))
                    r.push(Object.assign({ points: c.name === q ? 5 : 2.5, usage: 0 }, c));
        return r.sort((a, b) => b.points - a.points || b.usage - a.usage || a.name.localeCompare(b.name));
    }
    function namesOf(c) {
        return [c.short, c.name, c.alias ?? c.name];
    }
    function searchCommands(q) {
        const exact = c => namesOf(c).includes(q);
        return commands.filter(c => namesOf(c).some(n => n.startsWith(q)))
            .sort((a, b) => exact(b) - exact(a) || commands.indexOf(a) - commands.indexOf(b)); // QML's sort is not stable
    }
    function searchClips(q) {
        return q ? clips.filter(c => normalized(c.name).includes(q)) : clips;
    }
    function parseClip(line) {
        const t = line.indexOf("\t"), id = line.slice(0, t), s = line.slice(t + 1).trim();
        const img = s.match(/^\[\[ binary data .* (png|jpe?g|bmp|gif|webp) (\d+)x(\d+) \]\]$/);
        if (img)
            return { id, name: I18n.t("image"), detail: `${img[2]} x ${img[3]}`, image: true };
        if (/^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(s))
            return { id, name: s, detail: I18n.t("color"), color: s };
        return { id, name: s, detail: /^https?:\/\/\S+$/.test(s) ? I18n.t("link") : I18n.t("text") };
    }

    // Backspace on empty text keeps deleting the prompt itself: ":o " -> ":o" -> ":".
    function popPrompt() {
        const rest = UiState.panel === "theme" ? "" : UiState.prompt;
        UiState.open("commands", UiState.monitor);
        text = rest;
    }
    // A space after a command that has its own screen opens it.
    function openOnSpace() {
        const c = commands.find(c => ["o", "p", "t", "n", "h", "x"].includes(c.short) && namesOf(c).includes(normalized(text)));
        if (inCommands && c)
            c.run();
    }
    // 64 + "Return" -> "Super+Enter"
    function parseBind(b) {
        const parts = b.description.split(" | ");
        if (parts.length > 1)
            return { name: I18n.t(parts[1]), detail: parts[0].split("+").map(p => /^[a-z]/.test(p) ? I18n.t(p) : p).join("+") };
        const pretty = { return: "Enter", slash: "/", space: I18n.t("Space") };
        const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(m => b.modmask & m[0]).map(m => m[1]);
        return { name: I18n.t(b.description), detail: [...mods, pretty[b.key.toLowerCase()] ?? b.key].join("+") };
    }
    function move(n) {
        if (results.length)
            index = (index + n + results.length) % results.length;
    }
    function accept(i) {
        const r = results[i ?? index];
        if (!r)
            return;
        if (inHelp)
            return UiState.close();
        if (r.run)
            return r.run();
        UiState.close();
        if (r.id) {
            Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "_", r.id]);
        } else if (r.argv) {
            Quickshell.execDetached(r.argv);
        } else {
            const u = Object.assign({}, launches);
            u[r.app.id] = (u[r.app.id] ?? 0) + 1;
            launches = u;
            store.setText(JSON.stringify(u) + "\n");
            Quickshell.execDetached({
                command: (r.app.runInTerminal ? ["kitty", "-e"] : []).concat(r.app.command),
                workingDirectory: r.app.workingDirectory || Quickshell.env("HOME")
            });
        }
    }
    function remove() {
        if (!inClipboard || !current)
            return;
        const id = current.id, i = index;
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$1" | cliphist delete', "_", id]);
        clips = clips.filter(c => c.id !== id);
        index = Math.max(0, Math.min(i, results.length - 1));
    }

    Process {
        id: history
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.clips = text.split("\n").filter(l => l.includes("\t")).map(root.parseClip)
        }
    }
    Process {
        id: keys
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.shortcuts = JSON.parse(text).filter(b => b.description).map(root.parseBind)
        }
    }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/perigee/launches.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root.launches = JSON.parse(text());
            } catch (e) {}
        }
    }
}
