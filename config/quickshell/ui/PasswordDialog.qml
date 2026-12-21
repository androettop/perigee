import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    id: root
    readonly property AuthFlow request: agent.flow

    PolkitAgent { id: agent }
    LazyLoader {
        active: agent.isActive
        PanelWindow {
            id: window
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Qt.alpha("black", 0.5)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "perigee-password"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.centerIn: parent
                width: 460
                height: body.height + 48
                color: Theme.base
                border { width: 1; color: Theme.focusLine }
                transform: SlideIn { shown: window.visible; dy: 12 }
                Column {
                    id: body
                    x: 24; y: 24
                    width: parent.width - 48
                    spacing: 12
                    Row {
                        spacing: 10
                        Icon { anchors.verticalCenter: parent.verticalCenter; name: "lock"; color: Theme.highlight }
                        Label { text: I18n.t("administrator permission"); font.bold: true }
                    }
                    Label { width: parent.width; text: root.request?.message ?? ""; color: Theme.muted; wrapMode: Text.Wrap; maximumLineCount: 4 }
                    PasswordField {
                        id: password
                        width: parent.width
                        busy: !(root.request?.isResponseRequired ?? false)
                        plain: root.request?.responseVisible ?? false
                        onSubmitted: t => root.request.submit(t)
                        onCancelled: root.request?.cancelAuthenticationRequest()
                        Component.onCompleted: grabFocus()
                    }
                    Item {
                        width: parent.width
                        height: 34
                        Label {
                            height: 34
                            width: parent.width - buttons.width - 12
                            text: root.request?.supplementaryMessage || (root.request?.failed ? I18n.t("Wrong password") : "")
                            color: Theme.highlight
                        }
                        Row {
                            id: buttons
                            anchors.right: parent.right
                            spacing: 8
                            Button { width: cancelLabel.implicitWidth + 26; height: 34; onClicked: root.request?.cancelAuthenticationRequest(); Label { id: cancelLabel; anchors.centerIn: parent; text: I18n.t("cancel"); color: Theme.muted } }
                            Button { width: acceptLabel.implicitWidth + 26; height: 34; border { width: 1; color: Theme.highlight } onClicked: if (password.text && !password.busy) root.request.submit(password.text); Label { id: acceptLabel; anchors.centerIn: parent; text: I18n.t("accept") } }
                        }
                    }
                }
            }
            Connections {
                target: root.request
                function onAuthenticationFailed() {
                    password.reject();
                }
            }
        }
    }
}
