pragma Singleton

import QtQuick
import Quickshell

// Keyboard control of the theme panel.
Singleton {
    id: root

    property int section: 0 // 0 accent, 1 wallpaper, 2 windows
    property int row: 0
    property var before: ({})
    readonly property var sliders: [
        { key: "opacity", name: "opacity", min: 0.5, max: 1, step: 0.02, format: v => Math.round(v * 100) + "%" },
        { key: "gaps", name: "gaps", min: 0, max: 40, step: 2, format: v => v + " px" },
        { key: "border", name: "border", min: 0, max: 6, step: 1, format: v => v + " px" },
        { key: "rounding", name: "rounding", min: 0, max: 20, step: 1, format: v => v + " px" }
    ]

    Connections {
        target: UiState
        function onPanelChanged() {
            if (UiState.panel === "theme") {
                root.before = Theme.snapshot();
                root.section = 0;
                root.row = 0;
            }
        }
    }

    function adjust(a, v) {
        const r = Math.round(v / a.step) * a.step;
        Theme[a.key] = Math.max(a.min, Math.min(a.max, Math.round(r * 100) / 100));
    }
    function moveAccent(dx, dy) {
        const i = Theme.accentIndex, cell = i === 7 ? Theme.palette.indexOf(Theme.customAccent) : -1;
        if (cell >= 0) {
            const x = cell % 24 + dx, n = cell + dx + dy * 24;
            if (n < 0)
                Theme.chooseAccent(Theme.accents[6]);
            else if (x >= 0 && x < 24 && n < Theme.palette.length)
                Theme.paint(Theme.palette[n]);
        } else if (i >= 6 && dy > 0) {
            Theme.paint(Theme.palette[0]);
        } else {
            const n = dy > 0 && i >= 3 ? (i === 5 ? 7 : 6) : dy < 0 && i >= 6 ? (i === 7 ? 5 : 3) : i + dx + dy * 3;
            if (n >= 0 && n < Theme.accents.length)
                Theme.chooseAccent(Theme.accents[n]);
        }
    }
    function key(e) {
        const dx = e.key === Qt.Key_Right ? 1 : e.key === Qt.Key_Left ? -1 : 0;
        const dy = e.key === Qt.Key_Down ? 1 : e.key === Qt.Key_Up ? -1 : 0;
        if (e.key === Qt.Key_Escape) {
            Theme.set(before);
            UiState.close();
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            UiState.close();
        } else if (e.key === Qt.Key_Backspace) {
            Search.popPrompt();
        } else if (e.key === Qt.Key_Tab) {
            section = (section + 1) % 3;
        } else if (e.key === Qt.Key_Backtab) {
            section = (section + 2) % 3;
        } else if (section === 0) {
            moveAccent(dx, dy);
        } else if (section === 1) {
            const n = Wallpapers.entries.indexOf(Theme.wallpaper) + dx;
            if (n >= 0 && n < Wallpapers.entries.length)
                Theme.wallpaper = Wallpapers.entries[n];
        } else {
            row = Math.max(0, Math.min(sliders.length - 1, row + dy));
            const a = sliders[row];
            if (dx)
                adjust(a, Theme[a.key] + dx * a.step);
        }
    }
}
