pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell

// Bundled wallpapers come in 1080p and 1440p, drawn with pixels or dots. Images in ~/.local/share/wallpapers are listed too.
Singleton {
    id: root

    readonly property string bundled: Quickshell.env("HOME") + "/.config/hypr/wallpapers/"
    readonly property var entries: {
        const l = [...bundledNames, "gallery", "plain"];
        for (let i = 0; i < images.count; i++)
            l.push(images.get(i, "filePath"));
        for (const p of Theme.customWallpapers)
            if (!l.includes(p))
                l.push(p);
        return l;
    }

    readonly property var bundledNames: ["horizon", "nebula", "eclipse", "galaxy"]
    readonly property var bundledAccents: ({ horizon: "#2b83ff", nebula: "#9b5cff", eclipse: "#ff8a2b", galaxy: "#ffd23b" })

    function path(which, width) {
        if (which === "gallery")
            which = Theme.shown;
        if (which === "plain")
            return "";
        if (which.startsWith("/"))
            return "file://" + which.split("/").map(encodeURIComponent).join("/");
        return "file://" + bundled + which + ((Theme.adjustments[which]?.style ?? Theme.noAdjustment.style) === "dots" ? "-dots" : "") + (width > 1920 ? "-2560x1440.png" : "-1920x1080.png");
    }
    function currentFile(width, height) {
        const r = Theme.adjustment;
        return Theme.shown === "plain" ? "" : r.dither === "no" ? path(Theme.shown, width) : "file://" + bakedPath(r, width, height, r.color === "accent" ? Theme.accent : "");
    }
    function name(which) {
        return which.startsWith("/") ? which.split("/").pop().replace(/\.\w+$/, "") : I18n.t(which);
    }

    // In the gallery a new image joins it; otherwise it becomes the wallpaper.
    function add(file) {
        if (!entries.includes(file))
            Theme.customWallpapers = [...Theme.customWallpapers, file];
        if (Theme.wallpaper === "gallery")
            Theme.gallery = [...Theme.gallery.filter(w => w !== file), file];
        else
            Theme.wallpaper = file;
    }
    function remove(file) {
        Theme.customWallpapers = Theme.customWallpapers.filter(p => p !== file);
        if (Theme.wallpaper === file)
            Theme.wallpaper = "horizon";
        Theme.gallery = Theme.gallery.filter(p => p !== file);
    }
    // Baked files are named after everything that affects the result.
    readonly property string bakedDir: Quickshell.env("HOME") + "/.cache/perigee/wallpapers/"
    function bakedPath(adjustment, width, height, ink) {
        return bakedDir + Qt.md5(JSON.stringify([Theme.shown, adjustment, ink])) + `-${width}x${height}.png`;
    }

    // The most vivid color of the wallpaper, lightened until it reads on black. Computed once per image.
    readonly property string tinted: Theme.adjustment.dither === "color" && Theme.adjustment.color.startsWith("#") ? Theme.adjustment.color : ""
    readonly property string origin: tinted || Theme.shown
    onOriginChanged: updateAccent()
    Connections { target: Theme; function onRestored() { root.updateAccent(); } } // the saved accent may be from another wallpaper
    Component.onCompleted: updateAccent()
    function updateAccent() {
        quantizer.source = ""; // drops any computation in progress
        if (origin === Theme.wallpaperAccentSource)
            return;
        if (tinted)
            setAccent([Qt.color(tinted)]);
        else if (bundledAccents[Theme.shown]) {
            Theme.wallpaperAccentSource = origin;
            Theme.wallpaperAccent = bundledAccents[Theme.shown];
        }
        else if (Theme.shown === "plain")
            setAccent([]);
        else {
            quantizer.target = origin;
            quantizer.source = path(Theme.shown, 1920);
        }
    }
    function luminance(c) {
        const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }
    function setAccent(palette) {
        let best = null, vividness = 0.12;
        for (const c of palette) {
            const v = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
            if (v > vividness) {
                vividness = v;
                best = c;
            }
        }
        let color = Qt.color(Theme.accents[0].color);
        if (best) {
            let s = Math.max(best.hsvSaturation, 0.75);
            const h = best.hsvHue, v = Math.max(best.hsvValue, 0.92);
            do {
                color = Qt.hsva(h, s, v, 1);
                s -= 0.04;
            } while (luminance(color) < 0.2 && s > 0);
        }
        Theme.wallpaperAccentSource = origin;
        Theme.wallpaperAccent = color.toString();
    }
    ColorQuantizer {
        id: quantizer
        property string target: ""
        depth: 4
        rescaleSize: 96
        onColorsChanged: if (colors.length && source.toString() && target === root.origin) root.setAccent(colors)
    }

    FolderListModel {
        id: images
        folder: "file://" + Quickshell.env("HOME") + "/.local/share/wallpapers"
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        showDirs: false
    }
}
