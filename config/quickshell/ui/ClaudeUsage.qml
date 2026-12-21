import QtQuick
import qs.components
import qs.services

HoverDetail {
    id: root
    implicitWidth: summary.width + 16
    onClicked: {
        close();
        Claude.open();
    }
    onOpenChanged: Claude.detail = open

    Row {
        id: summary
        anchors.centerIn: parent
        spacing: 7
        ClaudeMascot { anchors.verticalCenter: parent.verticalCenter }
        Label { visible: Claude.loggedOut; height: Theme.barHeight; text: I18n.t("log in"); color: Claude.color }
        Column {
            visible: Claude.limits.length > 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: Claude.limits
                Rectangle {
                    id: track
                    required property var modelData
                    width: 40
                    height: 4
                    color: Theme.track
                    Rectangle {
                        width: Math.max(2, Math.round(40 * Math.min(100, track.modelData.usage) / 100))
                        height: 4
                        color: track.modelData.usage > 85 ? Claude.color : Theme.ink
                    }
                }
            }
        }
    }

    detail: Column {
        id: rows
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
            UsageRow {
                required property var modelData
                width: rows.width
                name: I18n.t(modelData.name)
                usage: modelData.usage
                alertColor: Claude.color
                note: Claude.timeLeft(modelData.resets)
            }
        }
    }
}
