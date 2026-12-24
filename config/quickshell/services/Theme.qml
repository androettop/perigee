pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Every visual value. What the user picks is saved to
// ~/.local/state/perigee/theme.json, which Hyprland reads too.
Singleton {
    id: root

    readonly property color base: "#0a0b0a"
    readonly property color ink: "#dcd9cf"
    readonly property color muted: "#aba99f"
    readonly property color faint: "#8d8b82"
    readonly property color line: "#33342f"
    readonly property color selection: "#22231f"
    readonly property color track: Qt.alpha(ink, 0.2)
    readonly property color warm: "#ecc98a" // for meters that are getting high, and then too high
    readonly property color hot: "#f2708a"
    readonly property var brands: ({
        ryzen: "#ff7a3d", amd: "#f0453a", intel: "#45d0e6", nvidia: "#8fce3c",
        apple: "#dcd9cf", snapdragon: "#ff4f5e", qualcomm: "#6f8cff", raspberry: "#ee4b7f", arm: "#22b8dc",
        vmware: "#86b6dd", virtualbox: "#4f9dff", qemu: "#ff8a2a", microsoft: "#38b6f5"
    })
    readonly property color focusLine: Qt.alpha(highlight, 0.45)

    // Sizes give every font a similar width; pixel fonts use their exact size.
    readonly property var fonts: [
        { name: "JetBrains Mono", family: "JetBrainsMono Nerd Font", fontSize: 14 },
        { name: "Geist Mono", family: "GeistMono Nerd Font", fontSize: 14 },
        { name: "Commit Mono", family: "CommitMono Nerd Font", fontSize: 14 },
        { name: "IBM Plex Mono", family: "BlexMono Nerd Font", fontSize: 14 },
        { name: "Space Mono", family: "SpaceMono Nerd Font", fontSize: 14 },
        { name: "0xProto", family: "0xProto Nerd Font", fontSize: 14 },
        { name: "Share Tech", family: "ShureTechMono Nerd Font", fontSize: 16 },
        { name: "IBM 3270", family: "3270 Nerd Font", fontSize: 19 },
        { name: "Terminus", family: "Terminess Nerd Font", fontSize: 16 },
        { name: "BigBlue", family: "BigBlueTermPlus Nerd Font", fontSize: 12 }
    ].filter((f, i) => i === 0 || Qt.fontFamilies().some(q => q.startsWith(f.family)))
    readonly property var selectedFont: fonts.find(f => f.name === typeface) ?? fonts[0]
    readonly property string font: selectedFont.family
    readonly property int fontSize: selectedFont.fontSize
    readonly property int barHeight: 32

    readonly property var accents: [
        { name: "blue", color: "#2b83ff" },
        { name: "vermilion", color: "#ee3a1f" },
        { name: "yellow", color: "#f2b200" },
        { name: "turquoise", color: "#00bfa5" },
        { name: "violet", color: "#9560ff" },
        { name: "magenta", color: "#f02c92" },
        { name: "from wallpaper", mode: "wallpaper", color: wallpaperAccent },
        { name: "custom", mode: "custom", color: customAccent }
    ]
    readonly property int accentIndex: accents.findIndex(a => a.mode ? a.mode === accentMode : accentMode === "preset" && a.color === accent)
    // Four rows of 23 hues plus a gray, from light to dark.
    readonly property var palette: swatches([[0.4, 1], [0.65, 1], [0.9, 0.97], [1, 0.75]], 1)
    readonly property var darkPalette: swatches([[0.7, 0.42], [0.7, 0.28], [0.65, 0.17], [0.5, 0.09]], 0.4)
    // 23 hues per row, saturation and value from each pair, then a gray.
    function swatches(rows, lightest) {
        const l = [];
        rows.forEach(([s, v], row) => {
            for (let i = 0; i < 23; i++)
                l.push(Qt.hsva(i / 23, s, v, 1).toString());
            l.push(Qt.hsva(0, 0, lightest * (1 - row * 0.17) * (lightest < 1 ? 0.6 : 1), 1).toString());
        });
        return l;
    }
    function paint(color) {
        accentMode = "custom";
        customAccent = accent = color;
    }
    function chooseAccent(a) {
        accentMode = a.mode ?? "preset";
        accent = a.color;
    }
    onWallpaperAccentChanged: if (accentMode === "wallpaper") accent = wallpaperAccent
    onCustomAccentChanged: if (accentMode === "custom") accent = customAccent

    property string accent: "#2b83ff"
    // What the interface paints with: the accent, eased into each new one.
    property color highlight: accent
    Behavior on highlight { ColorAnimation { duration: 1200; easing.type: Easing.InOutQuad } }
    property string accentMode: "wallpaper"  // preset, wallpaper or custom
    property string customAccent: "#7ac74f"
    property string wallpaperAccent: "#2b83ff" // set by Wallpapers
    property string wallpaperAccentSource: ""
    property string typeface: "JetBrains Mono"
    property string wallpaper: "horizon" // a wallpaper, or "gallery" to take turns through the gallery
    property var gallery: ["horizon", "nebula", "eclipse", "galaxy"]
    property int galleryMinutes: 30
    property string plainColor: "#141513"
    property real opacity: 0.88
    property int gaps: 14
    property int border: 1
    property int rounding: 0
    property var customWallpapers: []
    property var adjustments: ({})    // wallpaper -> overrides of noAdjustment
    readonly property var noAdjustment: ({ style: "dots", opacity: 1, dither: "no", color: "light", dotSize: 2, contrast: 1, shades: 3 })
    readonly property var adjustment: Object.assign({}, noAdjustment, adjustments[shown])

    // The wallpaper on screen. The gallery turn comes from the clock, so it is the same after a restart.
    readonly property string shown: wallpaper !== "gallery" ? wallpaper : gallery.length ? gallery[Math.floor(Math.max(0, now - galleryStart) / (galleryMinutes * 60000)) % gallery.length] : "plain"
    property real now: Date.now()
    property real galleryStart: 0 // picking the gallery starts it from its first wallpaper
    onWallpaperChanged: if (wallpaper === "gallery") galleryStart = Date.now()
    Timer { running: root.wallpaper === "gallery"; interval: 30000; repeat: true; onTriggered: root.now = Date.now() }

    readonly property var keys: ["accentMode", "customAccent", "wallpaperAccent", "wallpaperAccentSource", "accent", "typeface", "wallpaper", "gallery", "galleryMinutes", "galleryStart", "plainColor", "opacity", "gaps", "border", "rounding", "customWallpapers", "adjustments"]
    readonly property string path: Quickshell.env("HOME") + "/.local/state/perigee/theme.json"

    signal saved
    function snapshot() {
        const o = {};
        for (const k of keys)
            o[k] = root[k];
        return o;
    }
    signal restored
    function set(o) {
        for (const k of keys)
            if (o[k] !== undefined && typeof o[k] === typeof root[k])
                root[k] = o[k];
        galleryStart = galleryStart || Date.now();
        restored();
    }
    function resetAdjustment() {
        const r = Object.assign({}, adjustments);
        delete r[shown];
        adjustments = r;
    }
    function adjust(k, v) {
        const r = Object.assign({}, adjustments);
        r[shown] = Object.assign({}, r[shown], { [k]: v });
        adjustments = r;
    }

    Component.onCompleted: {
        for (const k of keys)
            root[k + "Changed"].connect(() => saver.restart());
    }
    Timer {
        id: saver
        interval: 300
        onTriggered: {
            file.setText(JSON.stringify(root.snapshot(), null, 2) + "\n");
            root.saved();
        }
    }

    onAccentChanged: applier.restart()
    onOpacityChanged: applier.restart()
    onGapsChanged: applier.restart()
    onBorderChanged: applier.restart()
    onRoundingChanged: applier.restart()
    onSelectedFontChanged: applier.restart()

    // GNOME only accepts these nine, so pick the closest hue.
    readonly property string gnome: {
        const c = Qt.color(accent), distance = t => Math.min(Math.abs(c.hsvHue * 360 - t), 360 - Math.abs(c.hsvHue * 360 - t));
        const shades = { blue: 213, teal: 185, green: 131, yellow: 41, orange: 23, red: 353, pink: 331, purple: 285 };
        return c.hsvSaturation < 0.2 ? "slate" : Object.keys(shades).reduce((a, b) => distance(shades[b]) < distance(shades[a]) ? b : a);
    }

    Timer {
        id: applier
        interval: 50
        running: true
        onTriggered: Quickshell.execDetached([Quickshell.shellPath("scripts/apply-theme.sh"),
            root.accent, String(root.opacity), String(root.gaps), String(root.border), String(root.rounding),
            root.font, String(root.fontSize * 0.75), root.gnome])
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoadFailed: root.set({})
        onLoaded: {
            try {
                root.set(JSON.parse(text()));
                if (root.accentIndex < 0) {
                    root.customAccent = root.accent;
                    root.accentMode = "custom";
                }
            } catch (e) {
                console.warn("could not read theme.json:", e);
            }
        }
    }
}
