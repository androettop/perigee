import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.ui
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        ScreenLayer {}
    }

    LockScreen {}
    PasswordDialog {}

    LazyLoader {
        active: UiState.settingsOpen
        SettingsWindow {}
    }

    Timer {
        id: copyTheme
        interval: 3000 // time to finish baking the wallpaper
        running: true
        onTriggered: {
            const s = Quickshell.screens[0];
            if (!s)
                return;
            const w = Math.round(s.width * s.devicePixelRatio), h = Math.round(s.height * s.devicePixelRatio);
            Quickshell.execDetached([Quickshell.shellPath("scripts/greeter.sh"), ...[Wallpapers.currentFile(w, h), Wallpapers.path(Theme.shown, w)].map(f => decodeURIComponent(f.replace("file://", "")))]);
        }
    }

    Connections { target: Theme; function onSaved() { copyTheme.restart(); } function onShownChanged() { copyTheme.restart(); } }
    Connections { target: Settings; function onSaved() { copyTheme.restart(); } }

    IpcHandler {
        target: "panel"
        function toggle(which: string): void {
            if (["open", "clipboard", "emoji", "theme", "notifications", "help", "exit", "session"].includes(which))
                UiState.toggle(which);
        }
        function close(): void {
            UiState.close();
        }
    }

    IpcHandler {
        target: "windows"
        function move(step: int): void {
            Switcher.move(step);
        }
        function choose(): void {
            Switcher.choose();
        }
    }

    IpcHandler {
        target: "theme"
        function accent(color: string): void {
            if (/^#[0-9a-f]{6}$/i.test(color))
                Theme.paint(color.toLowerCase());
        }
    }

    IpcHandler {
        target: "session"
        function run(what: string): void {
            if (["lock", "suspend", "exit", "reboot", "poweroff"].includes(what))
                Session.run(what);
        }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void {
            const v = ToplevelManager.toplevels.values.find(t => t.appId === "org.quickshell" && t.title === I18n.t("settings"));
            if (!UiState.settingsOpen || !v)
                UiState.openSettings();
            else if (v.activated)
                UiState.settingsOpen = false;
            else
                v.activate(); // it was covered or on another workspace
        }
    }

    IpcHandler {
        target: "capture"
        function start(what: string): void {
            Capture.start(what);
        }
    }

    IpcHandler {
        target: "brightness"
        function move(step: int): void {
            Brightness.move(step);
        }
    }
}
