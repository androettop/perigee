import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    property string panel: ""
    readonly property bool prompt: !["", "notifications", "windows"].includes(panel)

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: Theme.base
    WlrLayershell.layer: panel ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "perigee-bar"
    WlrLayershell.keyboardFocus: prompt ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The bar is always visible, so it holds the caffeine idle inhibitor.
    IdleInhibitor { window: root; enabled: Connectivity.caffeine }

    // The wheel changes the brightness on the left half and the volume on the right one.
    MouseArea {
        property real pending: 0 // touchpads send many small steps
        property bool wasLeft
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: e => {
            const left = e.x < width / 2;
            if (left !== wasLeft)
                pending = 0;
            wasLeft = left;
            pending += e.angleDelta.y / 24; // 5% per notch
            const step = Math.trunc(pending);
            pending -= step;
            if (!step)
                return;
            if (left)
                Brightness.move(step);
            else
                Audio.move(Audio.output, step);
        }
    }

    Loader {
        anchors { left: parent.left; leftMargin: 14; right: clocks.left; rightMargin: 22 }
        height: parent.height
        sourceComponent: root.prompt ? input : normal
    }
    ClockRow {
        id: clocks
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(Math.min((parent.width - width) / 2, right.x - 22 - width))
        withDate: Settings.showDate
    }
    RowLayout {
        id: right
        anchors { right: parent.right; rightMargin: 12 }
        height: parent.height
        spacing: 22 // the negative margins offset each button's own padding

        KeyHints {
            visible: root.panel === "theme"
            keys: [["tab", "section"], ["arrows", "choose"], ["enter", "save"], ["esc", "undo"]]
        }
        Button {
            visible: Capture.recording
            implicitWidth: duration.x + duration.width + 10
            implicitHeight: Theme.barHeight
            onClicked: Capture.stop()
            Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: Theme.highlight }
            Label { id: duration; x: 28; height: parent.height; text: Math.floor(Capture.seconds / 60) + ":" + String(Capture.seconds % 60).padStart(2, "0") }
        }
        Repeater {
            model: BarItems.order
            Loader {
                id: slot
                required property string modelData
                readonly property var extra: BarItems.extra(modelData)
                readonly property var kind: root.items[modelData]
                // Each item has some padding of its own, which does not count for the spacing
                Layout.leftMargin: -(extra ? 8 : kind?.left ?? 0)
                Layout.rightMargin: -(extra ? 8 : kind?.right ?? 0)
                visible: root.panel !== "theme" && (extra ? item?.shown ?? true : kind?.shown ?? false)
                sourceComponent: extra ? extra.bar : kind?.component ?? null
            }
        }
    }
    readonly property var items: ({
        privacy: { component: privacy, left: 8, right: 8, shown: Privacy.active },
        tray: { component: tray, left: 0, right: 6, shown: Settings.showTray },
        battery: { component: battery, left: 0, right: 0, shown: Settings.showBattery && SystemUsage.hasBattery },
        claude: { component: claude, left: 8, right: 8, shown: Claude.visible },
        resources: { component: resources, left: 8, right: 8, shown: Settings.showUsage },
        weather: { component: weather, left: 8, right: 8, shown: Weather.shown && !!Weather.data },
        notifications: { component: bell, left: 12, right: 12, shown: true }
    })
    Component { id: privacy; PrivacyBadge {} }
    Component { id: tray; Tray {} }
    Component { id: battery; Battery {} }
    Component { id: claude; ClaudeUsage {} }
    Component { id: resources; UsageMeters {} }
    Component { id: weather; WeatherBadge {} }
    Component {
        id: bell
        Button {
            implicitWidth: 40
            implicitHeight: Theme.barHeight
            active: root.panel === "notifications"
            onClicked: UiState.toggle("notifications", root.screen.name)
            Icon { anchors.centerIn: parent; name: "bell"; color: Settings.doNotDisturb ? Theme.faint : Theme.ink }
            Rectangle {
                visible: Notifications.unseen.length > 0
                x: 24; y: 7; width: 8; height: 8; radius: 4
                color: Theme.highlight
            }
        }
    }

    Rectangle {
        visible: !root.prompt
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }

    Component {
        id: normal
        RowLayout {
            spacing: 26
            Workspaces { screen: root.screen }
            BarTitle { Layout.fillWidth: true; Layout.fillHeight: true; screen: root.screen }
        }
    }
    Component {
        id: input
        Prompt {}
    }
}
