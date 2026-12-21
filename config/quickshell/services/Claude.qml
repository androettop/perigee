pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Plan limits as reported by Claude Code's own /usage command, which spends no tokens.
Singleton {
    id: root

    readonly property color color: "#d97757"
    property bool detail: false
    property var limits: [] // { name, usage, resets (Date or null) }
    property double lastUpdate: 0
    property bool installed: false
    property bool loggedOut: false
    readonly property var app: DesktopEntries.applications.values.find(a => ["com.anthropic.Claude", "claude-desktop"].includes(a.id)) ?? null
    readonly property bool visible: Settings.showClaude && (installed || app !== null)

    onDetailChanged: if (detail && Date.now() - lastUpdate > 60000) fetch()

    function fetch() {
        if (Settings.showClaude && !script.running)
            script.running = true;
    }
    function open() {
        const inTerminal = c => ["kitty", "sh", "-c", 'PATH="$HOME/.local/bin:$PATH" exec ' + c];
        Quickshell.execDetached({
            command: loggedOut ? inTerminal("claude auth login") : app ? app.command : inTerminal("claude"),
            workingDirectory: Quickshell.env("HOME")
        });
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
        const l = [];
        for (const r of text.split("\n")) {
            const m = /^Current (session|week(?: \(all models\))?): (\d+)% used(?:.*resets (.+))?/.exec(r);
            if (m)
                l.push({ name: m[1] === "session" ? "5 hours" : "week", usage: Number(m[2]), resets: parseDate(m[3]) });
        }
        if (!l.length)
            return;
        limits = l;
        lastUpdate = Date.now();
    }
    function timeLeft(d) {
        const m = Math.round((d - Date.now()) / 60000), h = Math.floor(m / 60);
        return !d || m <= 0 ? "" : h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + String(m % 60).padStart(2, "0") : m + " min";
    }

    Process {
        id: script
        // An empty folder and no MCP servers make it start faster and leave no saved session.
        command: ["sh", "-c", 'PATH="$HOME/.local/bin:$PATH"; command -v claude >/dev/null || { echo missing; exit; }; d="${XDG_RUNTIME_DIR:-/tmp}/perigee-claude"; mkdir -p "$d" && cd "$d" || exit; case "$(timeout 10 claude auth status </dev/null 2>/dev/null)" in *\'"loggedIn": false\'*) echo "logged-out"; exit;; esac; exec timeout 30 claude -p /usage --no-session-persistence --strict-mcp-config </dev/null 2>/dev/null']
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    Timer { interval: root.loggedOut ? 15000 : 300000; repeat: true; running: Settings.showClaude; triggeredOnStart: true; onTriggered: root.fetch() }
}
