pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Plan limits as reported by Claude Code's own /usage command, which spends no tokens,
// and the open sessions that wait for an answer.
Singleton {
    id: root

    readonly property color color: "#d97757"
    property bool detail: false
    property var limits: [] // { name, usage, resets (Date or null) }
    property string plan: ""
    property var sessions: [] // those that wait or have finished: { pid, name, since, reason, window }
    property var seen: ({}) // pid -> the "since" of the finished turn the user has already looked at
    readonly property var waiting: sessions.filter(s => s.reason !== "finished" || seen[s.pid] !== s.since)
    // Having its window in front is enough
    readonly property string front: {
        const w = ToplevelManager.activeToplevel, t = w ? Hyprland.toplevels.values.find(t => t.wayland === w) : null; // Hyprland's own one stays the same on an empty workspace
        return t ? "0x" + t.address : "";
    }
    onFrontChanged: look()
    onSessionsChanged: look()
    function look() {
        const l = waiting.filter(s => s.reason === "finished" && s.window === front);
        if (l.length)
            seen = Object.assign({}, seen, ...l.map(s => ({ [s.pid]: s.since })));
    }
    property double lastUpdate: 0
    property double now: Date.now()
    property bool installed: false
    property bool loggedOut: false
    readonly property var app: DesktopEntries.applications.values.find(a => ["com.anthropic.Claude", "claude-desktop"].includes(a.id)) ?? null
    readonly property bool visible: Settings.showClaude && (installed || app !== null)

    onDetailChanged: {
        now = Date.now();
        if (detail && now - lastUpdate > 60000)
            fetch();
    }
    Timer { interval: 5000; repeat: true; running: root.detail; onTriggered: root.now = Date.now() }

    function fetch() {
        if (Settings.showClaude && !script.running)
            script.running = true;
    }
    // Go to the session that calls, or to its window, or open it if there is none
    function open() {
        if (loggedOut)
            launch("claude auth login");
        else if (waiting.length)
            focus(waiting[0]);
        else
            shower.running = true;
    }
    function openNamed(name) {
        Quickshell.execDetached([Quickshell.shellPath("scripts/claude.sh"), "named", name]);
    }
    function launch(command) {
        Quickshell.execDetached({
            command: app && !loggedOut ? app.command : ["kitty", "sh", "-c", 'PATH="$HOME/.local/bin:$PATH" exec ' + command],
            workingDirectory: Quickshell.env("HOME")
        });
    }
    Process {
        id: shower
        command: [Quickshell.shellPath("scripts/claude.sh"), "show", root.app?.startupClass || root.app?.id || ""]
        onExited: code => {
            if (code !== 0)
                root.launch("claude");
        }
    }
    function focus(session) {
        Quickshell.execDetached([Quickshell.shellPath("scripts/claude.sh"), "focus", String(session.pid)]);
    }
    function levelColor(usage) {
        return usage >= 80 ? color : usage >= 60 ? Theme.warm : Theme.ink;
    }
    // "Dec 22, 2:40am" or "2:40am"
    function parseDate(s) {
        const m = /^(?:(\w{3}) (\d+),? )?(?:at )?(\d+)(?::(\d+))?(am|pm)/.exec(s ?? "");
        if (!m)
            return null;
        const d = new Date();
        d.setHours(m[3] % 12 + (m[5] === "pm" ? 12 : 0), m[4] ?? 0, 0, 0);
        const month = "JanFebMarAprMayJunJulAugSepOctNovDec".indexOf(m[1] ?? "?") / 3;
        if (month >= 0)
            d.setMonth(month, m[2]);
        if (d < Date.now() - 86400000) // in December, "Jan 2" is next year
            d.setFullYear(d.getFullYear() + 1);
        return d;
    }
    function parse(text) {
        installed = text.trim() !== "missing";
        loggedOut = text.trim() === "logged-out";
        if (!installed || loggedOut) {
            limits = [];
            return;
        }
        const tier = /^Plan: (.+)$/m.exec(text)?.[1] ?? ""; // "pro", "max_5x"
        plan = tier.charAt(0).toUpperCase() + tier.slice(1).replace(/_/g, " ");
        const l = [];
        for (const r of text.split("\n")) {
            const m = /^Current (session|week(?: \(all models\))?): (\d+)% used(?:.*resets (.+))?/.exec(r);
            if (m)
                l.push({ name: m[1] === "session" ? "Current session" : "Current week (all models)", usage: Number(m[2]), resets: parseDate(m[3]) });
        }
        if (!l.length)
            return;
        limits = l;
        lastUpdate = now = Date.now();
    }
    function timeLeft(d) {
        const m = Math.round((d - now) / 60000), h = Math.floor(m / 60);
        return !d || m <= 0 ? "" : h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + m % 60 + " min" : m + " min";
    }
    function resetText(d) {
        if (!d || d <= now)
            return "";
        const today = d.toDateString() === new Date(now).toDateString();
        const day = today ? I18n.t("today") : I18n.days[d.getDay()] + " " + d.getDate() + " " + I18n.months[d.getMonth()];
        return I18n.t("Resets") + " " + day + " " + Qt.formatTime(d, "HH:mm") + " · " + I18n.t("in") + " " + timeLeft(d);
    }
    function ago(time) {
        const m = Math.floor((now - time) / 60000), h = Math.floor(m / 60);
        return m < 1 ? I18n.t("just now") : I18n.t("%1 ago").replace("%1", h >= 24 ? Math.floor(h / 24) + " d" : h > 0 ? h + " h" : m + " min");
    }

    Process {
        id: script
        command: [Quickshell.shellPath("scripts/claude.sh"), "usage"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    Process {
        command: [Quickshell.shellPath("scripts/claude.sh"), "waiting"]
        running: Settings.showClaude && root.installed
        onRunningChanged: if (!running) root.sessions = []
        stdout: SplitParser {
            onRead: line => {
                if (line !== JSON.stringify(root.sessions))
                    root.sessions = JSON.parse(line);
            }
        }
    }
    Timer { interval: root.loggedOut ? 15000 : 300000; repeat: true; running: Settings.showClaude; triggeredOnStart: true; onTriggered: root.fetch() }
}
