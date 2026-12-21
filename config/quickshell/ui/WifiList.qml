import QtQuick
import Quickshell.Networking
import qs.components
import qs.services

Column {
    id: root
    property string asking: ""
    property string error: ""
    onVisibleChanged: {
        asking = "";
        error = "";
    }

    Repeater {
        model: root.visible ? Connectivity.networks : []
        Column {
            id: network
            required property var modelData
            width: root.width
            Connections {
                target: network.modelData
                function onConnectionFailed(ratio) {
                    root.error = network.modelData.name;
                    root.asking = network.modelData.name;
                }
            }
            Button {
                width: parent.width
                height: 32
                onClicked: {
                    root.error = "";
                    if (network.modelData.connected)
                        network.modelData.disconnect();
                    else if (Connectivity.needsPassword(network.modelData))
                        root.asking = root.asking === network.modelData.name ? "" : network.modelData.name;
                    else
                        network.modelData.connect();
                }
                Label { x: 18; width: 230; height: 32; text: network.modelData.name }
                Label {
                    anchors { right: parent.right; rightMargin: network.modelData.connected ? 38 : 18 }
                    height: 32
                    text: network.modelData.stateChanging ? I18n.t("connecting") : Math.round(network.modelData.signalStrength * 100) + "%"
                    color: Theme.faint
                }
                Rectangle {
                    visible: network.modelData.connected
                    anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    width: 8; height: 8
                    color: Theme.highlight
                }
            }
            Rectangle {
                visible: root.asking === network.modelData.name && !network.modelData.connected && !network.modelData.stateChanging
                x: 18
                width: parent.width - 36
                height: 34
                color: "transparent"
                border { width: 1; color: Theme.focusLine }
                onVisibleChanged: if (visible) password.forceActiveFocus()
                Label {
                    visible: password.text === ""
                    x: 12; height: 34
                    text: root.error === network.modelData.name ? I18n.t("it failed, try again") : I18n.t("password")
                    color: root.error === network.modelData.name ? Theme.highlight : Theme.faint
                }
                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    echoMode: TextInput.Password
                    passwordCharacter: "*"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    onAccepted: {
                        root.error = "";
                        network.modelData.connectWithPsk(text);
                        text = "";
                        root.asking = "";
                    }
                    Keys.onEscapePressed: root.asking = ""
                }
            }
        }
    }
    Label {
        visible: Connectivity.networks.length === 0
        x: 18; height: 32
        text: I18n.t("Searching…")
        color: Theme.muted
    }
}
