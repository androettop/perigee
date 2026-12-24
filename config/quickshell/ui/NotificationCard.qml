import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.services

Rectangle {
    id: root
    required property var modelData
    readonly property var action: Notifications.action(modelData)
    property bool floating: false
    readonly property string app: Notifications.appOf(modelData)
    readonly property string session: Notifications.claudeSession(modelData) ?? ""
    readonly property bool fromClaude: Notifications.claudeSession(modelData) !== null
    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
    readonly property string picture: modelData.image || (modelData.appIcon ? Quickshell.iconPath(modelData.appIcon, true) : "")
    readonly property var group: floating ? [] : Notifications.groups[app] ?? []
    readonly property bool isHead: group.length > 1 && group[0] === modelData
    readonly property bool expanded: Notifications.expandedApps.includes(app)
    height: body.height + 47
    color: floating ? Theme.base : area.containsMouse ? Qt.alpha(Theme.selection, 0.6) : "transparent"
    border { width: floating ? 1 : 0; color: critical ? Theme.highlight : Theme.line }

    RetainableLock { object: root.modelData; locked: true } // keeps it alive while it animates out
    Timer {
        interval: Settings.toastSeconds * 1000
        running: root.floating && !root.critical && !Notifications.hovering
        onTriggered: Notifications.hideToast(root.modelData)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Notifications.hideToast(root.modelData);
            Notifications.activate(root.modelData);
        }
    }
    Row {
        x: 18; y: 10
        spacing: 12
        ClaudeMascot { visible: root.fromClaude; y: 8 }
        Image { visible: root.picture !== "" && !root.fromClaude; y: 5; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: root.picture; fillMode: Image.PreserveAspectCrop }
        Label { width: Math.min(implicitWidth, 240); height: 26; text: root.app || I18n.t("notification"); font.bold: true }
        Label { height: 26; text: Notifications.arrivals[root.modelData.id] ?? ""; color: Theme.muted }
        Rectangle {
            visible: root.isHead
            y: 3; width: groupLabel.implicitWidth + 14; height: 20
            color: "transparent"
            border { width: 1; color: groupArea.containsMouse ? Theme.focusLine : Theme.line }
            Label { id: groupLabel; anchors.centerIn: parent; text: root.expanded ? I18n.t("less") : "+" + (root.group.length - 1); color: groupArea.containsMouse ? Theme.ink : Theme.muted }
            MouseArea { id: groupArea; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notifications.toggleGroup(root.app) }
        }
    }
    Button {
        anchors { right: parent.right; rightMargin: 8 }
        y: 7; width: 32; height: 32
        onClicked: root.isHead && !root.expanded ? Notifications.dismissGroup(root.app) : root.modelData.dismiss()
        Icon { anchors.centerIn: parent; name: "cross" }
    }
    Label {
        id: body
        x: 18; y: 36
        width: actionLabel.x - x - (actionLabel.visible ? 12 : 0)
        text: (root.fromClaude ? root.session : Notifications.plainText(root.modelData.summary)) + (root.modelData.body ? "\n" + Notifications.plainText(root.modelData.body) : "")
        color: Theme.muted
        wrapMode: Text.Wrap
        maximumLineCount: 4
        lineHeight: 24
        lineHeightMode: Text.FixedHeight
    }
    Label {
        id: actionLabel
        visible: !!root.action
        anchors { right: parent.right; rightMargin: 18; bottom: body.bottom }
        width: visible ? Math.min(implicitWidth, 140) : 0
        height: 24
        text: root.action?.text.toLowerCase() ?? ""
        color: Theme.highlight
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.action.invoke() }
    }
    Rectangle { visible: !root.floating; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.track }
}
