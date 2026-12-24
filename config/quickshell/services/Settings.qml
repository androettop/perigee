pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Everything configurable that is not visual (see Theme). Saved to
// ~/.local/state/perigee/settings.json, which Hyprland reads too.
Singleton {
    id: root

    property string language: "system" // or "es", "en"

    property bool showTray: true
    property bool showUsage: true
    property bool showPrivacy: true
    property bool showClaude: false
    property bool showBattery: true
    property bool showDate: true
    property bool showWeather: true
    property var barOrder: [] // keys of BarItems; empty is the usual order
    property var usageHidden: [] // "cpu", "ram" or the name of a GPU
    property bool usagePercent: true
    property bool usageTemperature: false
    property bool usageVideoMemory: false
    property string usageMemory: "percent" // percent, used, free, both
    property string claudeLimits: "both" // both, session, week
    property string city: "" // "City" or "City, state"
    property int workspaces: 5
    property var clocks: [""] // "" is the local time

    property bool doNotDisturb: false
    property int toastSeconds: 8
    property int lockMinutes: 10 // 0 is never
    property int screenOffMinutes: 15
    property int suspendMinutes: 0
    property int warmth: 4200
    property string nightSchedule: "no" // no, hours, sun
    property int nightFrom: 1260 // minutes of the day
    property int nightTo: 420
    property int brightness: 100 // software brightness only
    property bool mixerOpen: true

    property string recordAudio: "no" // no, system, microphone
    property bool saveScreenshots: false
    property bool editScreenshots: false

    // Applied by Hyprland
    property string keyboard: "us:"
    property real sensitivity: 0
    property bool naturalScroll: false
    property bool focusFollowsMouse: true
    property bool animations: true
    property var monitors: ({}) // name -> "mode|position|scale"

    readonly property var keys: ["language", "showTray", "showUsage", "showPrivacy", "showClaude", "showBattery", "showDate", "showWeather", "barOrder", "usageHidden", "usagePercent", "usageTemperature", "usageVideoMemory", "usageMemory", "claudeLimits", "city", "workspaces", "clocks",
        "doNotDisturb", "toastSeconds", "lockMinutes", "screenOffMinutes", "suspendMinutes", "warmth", "nightSchedule", "nightFrom", "nightTo", "brightness", "mixerOpen", "recordAudio", "saveScreenshots", "editScreenshots"].concat(hyprlandKeys)
    readonly property var hyprlandKeys: ["keyboard", "sensitivity", "naturalScroll", "focusFollowsMouse", "animations", "monitors"]
    property bool loaded: false
    signal saved
    property bool needsReload: false

    function change(k) {
        if (!loaded)
            return;
        if (hyprlandKeys.includes(k))
            needsReload = true;
        saver.restart();
    }
    Component.onCompleted: {
        for (const k of keys)
            root[k + "Changed"].connect(() => root.change(k));
        loaded = true;
    }
    Timer {
        id: saver
        interval: 300
        onTriggered: {
            const o = {};
            for (const k of root.keys)
                o[k] = root[k];
            file.setText(JSON.stringify(o, null, 2) + "\n");
            root.saved();
            if (root.needsReload)
                Quickshell.execDetached(["hyprctl", "reload"]);
            root.needsReload = false;
        }
    }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/perigee/settings.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            root.loaded = false; // reading the file is not a change: saving would reload Hyprland for nothing
            try {
                const o = JSON.parse(text());
                for (const k of root.keys)
                    if (typeof o[k] === typeof root[k])
                        root[k] = o[k];
            } catch (e) {
                console.warn("could not read settings.json:", e);
            }
            root.loaded = true;
        }
    }
}
