import QtQuick
import qs.components
import qs.services

HoverDetail {
    id: root
    implicitWidth: summary.width + 16
    detailWidth: 416
    onClicked: {
        close();
        Claude.open();
    }
    onOpenChanged: Claude.detail = open

    // A session waits for the user, who is not looking at the panel yet
    readonly property bool calling: visible && Claude.waiting.length > 0 && !open

    Rectangle {
        id: glow
        anchors.fill: parent
        color: Theme.warm
        opacity: 0
        SequentialAnimation {
            running: root.calling
            loops: Animation.Infinite
            onStopped: glow.opacity = 0
            NumberAnimation { target: glow; property: "opacity"; to: 0.2; duration: 350; easing.type: Easing.InOutQuad }
            PauseAnimation { duration: 200 }
            NumberAnimation { target: glow; property: "opacity"; to: 0; duration: 350; easing.type: Easing.InOutQuad }
            PauseAnimation { duration: 200 }
        }
    }

    Row {
        id: summary
        anchors.centerIn: parent
        spacing: 8
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: mascot.width
            height: mascot.height
            ClaudeMascot { id: mascot }
            // Two hops and a rest, to call for attention
            SequentialAnimation {
                running: root.calling
                loops: Animation.Infinite
                onStopped: mascot.y = 0
                SequentialAnimation {
                    loops: 2
                    NumberAnimation { target: mascot; property: "y"; to: -6; duration: 150; easing.type: Easing.OutQuad }
                    NumberAnimation { target: mascot; property: "y"; to: 0; duration: 150; easing.type: Easing.InQuad }
                }
                PauseAnimation { duration: 800 }
            }
        }
        Label { visible: Claude.loggedOut; height: Theme.barHeight; text: I18n.t("log in"); color: Claude.color }
        Repeater {
            model: Claude.limits.filter(l => Settings.claudeLimits === "both" || (Settings.claudeLimits === "session") === (l.name === "Current session"))
            Row {
                required property var modelData
                required property int index
                spacing: 8
                Rectangle { visible: parent.index > 0; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 12; color: Theme.line }
                Label { height: Theme.barHeight; text: parent.modelData.usage + "%"; color: Claude.levelColor(parent.modelData.usage) }
            }
        }
    }

    detail: Column {
        id: rows
        Item {
            width: parent.width
            height: 52
            ClaudeMascot { x: 2; y: 12; dot: 2 }
            Label { x: 54; y: 2; height: 24; text: "Claude Code"; font.bold: true }
            Label {
                x: 54; y: 25; width: parent.width - x; height: 24
                text: [Claude.plan && "Plan " + Claude.plan, Claude.lastUpdate && I18n.t("updated") + " " + Claude.ago(Claude.lastUpdate)].filter(s => s).join(" · ")
                color: Theme.muted
            }
        }
        Label {
            visible: Claude.waiting.length > 0
            height: 32
            text: Claude.waiting.length === 1 ? I18n.t("1 session is waiting for you") : I18n.t("%1 sessions are waiting for you").replace("%1", Claude.waiting.length)
            color: Theme.highlight
            font.bold: true
        }
        Repeater {
            model: Claude.waiting.slice(0, 4)
            Item {
                id: session
                required property var modelData
                width: rows.width
                height: 64
                Button {
                    width: parent.width
                    height: 58
                    color: hovered ? Theme.line : Theme.selection
                    onClicked: {
                        root.close();
                        Claude.focus(session.modelData);
                    }
                    Label { id: age; anchors { right: parent.right; rightMargin: 12 } y: 6; height: 23; text: Claude.ago(session.modelData.since); color: Theme.muted }
                    Label { x: 12; y: 6; width: age.x - x - 12; height: 23; text: session.modelData.name; color: Theme.muted }
                    Label { x: 12; y: 29; height: 23; text: I18n.t({ "permission prompt": "Needs your permission", "finished": "Finished, your turn" }[session.modelData.reason] ?? "Needs your answer") }
                }
            }
        }
        Label {
            visible: Claude.limits.length === 0
            width: parent.width
            topPadding: 4; bottomPadding: 4
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            text: I18n.t(Claude.loggedOut ? "Claude Code is not logged in. Click to log in." : "No usage data.")
            color: Theme.muted
        }
        Repeater {
            model: Claude.limits
            Item {
                id: limit
                required property var modelData
                readonly property color level: Claude.levelColor(modelData.usage)
                width: rows.width
                height: 92
                Divider { y: 5 }
                Label { y: 14; height: 24; text: I18n.t(limit.modelData.name); font.bold: true }
                Rectangle {
                    y: 48
                    width: parent.width - 96
                    height: 6
                    color: Theme.track
                    Rectangle { width: parent.width * Math.min(100, limit.modelData.usage) / 100; height: 6; color: limit.level }
                }
                Label { anchors.right: parent.right; y: 39; height: 24; text: limit.modelData.usage + "% " + I18n.t("used"); color: limit.level }
                Label { y: 63; height: 24; text: Claude.resetText(limit.modelData.resets); color: Theme.muted }
            }
        }
    }
}
