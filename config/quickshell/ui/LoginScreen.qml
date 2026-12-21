import QtQuick
import QtQuick.Window
import qs.components
import qs.services

Rectangle {
    id: root
    property string image
    property string fallback
    property bool withPower: false
    property alias field: password
    property string message
    property bool busy
    property string user
    signal submitted(string password)

    color: Theme.plainColor
    Image {
        id: wallpaper
        property bool missing: false
        source: missing ? root.fallback : root.image
        onStatusChanged: if (status === Image.Error && root.fallback) missing = true
        opacity: Theme.adjustment.dither === "no" ? Theme.adjustment.opacity : 1
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * Screen.devicePixelRatio, root.height * Screen.devicePixelRatio)
    }
    Rectangle { anchors.fill: parent; color: Theme.base; opacity: 0.66 }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.verticalCenter; bottomMargin: 24 }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Clocks.entries[0]?.time ?? ""
            font { pixelSize: 104; bold: true }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Clocks.entries[0] ? Clocks.entries[0].day + " " + Clocks.entries[0].month : ""
            color: Theme.muted
        }
    }
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: 40 }
        spacing: 10
        Label { anchors.horizontalCenter: parent.horizontalCenter; visible: text !== ""; text: root.user; color: Theme.muted }
        PasswordField { id: password; busy: root.busy; onSubmitted: t => root.submitted(t) }
        Label { // always takes its space, so nothing moves
            anchors.horizontalCenter: parent.horizontalCenter
            height: 26
            width: Math.min(implicitWidth, 600)
            text: root.message || " "
            color: Theme.highlight
        }
    }
    Row {
        visible: root.withPower
        anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
        id: power
        property string hovered: ""
        Repeater {
            model: [["suspend", "pause", "suspend"], ["reboot", "restart", "reboot"], ["poweroff", "power", "power off"]]
            Button {
                id: key
                required property var modelData
                width: 40; height: 40
                onClicked: Session.run(modelData[0])
                onHoveredChanged: power.hovered = hovered ? modelData[2] : ""
                Icon { anchors.centerIn: parent; name: key.modelData[1]; color: key.hovered ? Theme.ink : Theme.muted }
            }
        }
        Label { height: 40; leftPadding: 8; text: power.hovered ? I18n.t(power.hovered) : ""; color: Theme.muted }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 18
        Repeater {
            model: Clocks.entries.slice(1)
            Row {
                required property var modelData
                spacing: 8
                Flag { anchors.verticalCenter: parent.verticalCenter; country: parent.modelData.flag }
                Label { text: parent.modelData.time; color: Theme.muted }
            }
        }
        Battery { visible: SystemUsage.hasBattery; anchors.verticalCenter: parent.verticalCenter }
    }
}
