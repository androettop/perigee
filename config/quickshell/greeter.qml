import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.ui
import qs.services

// The login screen, opened by greetd through hypr/greeter.lua. It shares its look with the lock screen.
// It runs as another user, so it reads the copy of the theme that scripts/greeter.sh leaves in /var/lib/perigee.
ShellRoot {
    id: root
    property string password
    property string message
    signal rejected

    function login(password) {
        root.password = password;
        message = "";
        Greetd.createSession(userFile.text().trim());
    }
    function fail(reason) {
        password = "";
        message = reason;
        rejected();
    }

    FileView { id: userFile; path: Quickshell.env("HOME") + "/user"; blockLoading: true }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (error)
                root.message = message;
            // Informational messages need an (empty) answer too, or greetd waits forever.
            Greetd.respond(responseRequired ? root.password : "");
        }
        function onAuthFailure(message) {
            root.fail(I18n.t("Wrong password"));
        }
        function onError(error) {
            if (!root.message) // a failed login is followed by a dropped connection
                root.fail(error);
        }
        function onReadyToLaunch() {
            root.password = "";
            Greetd.launch(["bash", "-lc", "exec start-hyprland"]);
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: window
            required property var modelData
            readonly property bool primary: modelData === Quickshell.screens[0]
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.plainColor
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "perigee-greeter"
            WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            LoginScreen {
                id: form
                anchors.fill: parent
                image: Theme.shown === "plain" ? "" : "file://" + Quickshell.env("HOME") + "/wallpaper"
                user: userFile.text().trim()
                message: root.message
                busy: Greetd.state !== GreetdState.Inactive
                fallback: "file://" + Quickshell.shellDir + "/../hypr/wallpapers/horizon-dots-" + (width > 1920 ? "2560x1440" : "1920x1080") + ".png"
                withPower: true
                onSubmitted: c => root.login(c)
                Component.onCompleted: field.grabFocus()
            }
            Connections {
                target: root
                function onRejected() {
                    form.field.reject();
                }
            }
        }
    }
}
