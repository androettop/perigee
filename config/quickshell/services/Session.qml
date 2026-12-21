pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

Singleton {
    id: root

    property bool locked: false
    property string message: ""
    readonly property bool checking: pam.active
    signal rejected

    // Reloads Hyprland's config and starts the interface again, from outside so it survives.
    function reload() {
        Quickshell.execDetached(["sh", "-c", 'hyprctl reload; pkill -x qs; sleep 0.5; hyprctl dispatch "hl.dsp.exec_cmd(\\"qs\\")"']);
    }

    function run(what) {
        UiState.close();
        if (what === "lock")
            lock();
        else if (what === "exit")
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
        else
            Quickshell.execDetached(["systemctl", what]);
    }
    function lock() {
        if (locked)
            return;
        message = "";
        locked = true;
    }
    function unlock(password) {
        if (pam.active || !password)
            return;
        message = "";
        pam.password = password;
        if (!pam.start())
            message = I18n.t("Could not check the password.");
    }
    function setScreenPower(on) {
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "' + (on ? "on" : "off") + '" })']);
    }

    // If Quickshell crashes while locked, it locks again on restart.
    onLockedChanged: marker.setText(locked ? "1" : "0")
    FileView {
        id: marker
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/perigee-locked"
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: if (text() === "1") root.locked = true
    }
    PamContext {
        id: pam
        property string password
        config: "login"
        onPamMessage: {
            if (responseRequired)
                respond(password);
            else if (messageIsError)
                root.message = message;
        }
        onCompleted: r => {
            password = "";
            if (r === PamResult.Success) {
                root.locked = false;
                return;
            }
            root.message = root.message || I18n.t("Wrong password");
            root.rejected();
        }
    }

    // Zero minutes means never.
    // Changing the timeout of an existing IdleMonitor stops its signals (Quickshell 0.3), so each timeout gets a new one.
    readonly property var timeouts: Connectivity.caffeine ? [] : [
        ["lock", locked ? 0 : Settings.lockMinutes * 60],
        ["screen", locked && Settings.screenOffMinutes ? 60 : Settings.screenOffMinutes * 60],
        ["suspend", Settings.suspendMinutes * 60]
    ].filter(e => e[1] > 0).map(e => e.join(" "))
    Variants {
        model: root.timeouts
        IdleMonitor {
            required property string modelData
            readonly property string what: modelData.split(" ")[0]
            timeout: Number(modelData.split(" ")[1])
            onIsIdleChanged: {
                if (what === "screen")
                    root.setScreenPower(!isIdle);
                else if (isIdle)
                    root.run(what);
            }
        }
    }
    // Locks before any suspend, whoever asks for it. The delay inhibitor gives it time to do so.
    Process {
        id: sleepWatcher
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay", "--who=perigee", "--why=lock", "sh", "-c",
            "setpriv --pdeathsig TERM stdbuf -oL gdbus monitor --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1 | grep -m1 -q 'PrepareForSleep (true' && qs ipc call session run lock && sleep 0.4"]
        onExited: again.start()
    }
    Timer { id: again; interval: 3000; onTriggered: sleepWatcher.running = true }
}
