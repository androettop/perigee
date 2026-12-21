import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    property string detail: ""
    readonly property bool detailOn: detail === "sound" ? !muted : detail === "wifi" ? Networking.wifiEnabled : Connectivity.bt?.enabled ?? false
    readonly property bool muted: Audio.output?.audio?.muted ?? true

    anchors { top: true; right: true; bottom: true }
    exclusiveZone: 0
    implicitWidth: 400
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-notifications"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: if (!visible) {
        detail = "";
        calendar.offset = 0;
    }
    onDetailChanged: {
        Connectivity.search(detail);
        if (!detail)
            background.forceActiveFocus();
    }
    onDetailOnChanged: if (detailOn) Connectivity.search(detail)

    property string uptime

    FileView { id: uptimeFile; path: "/proc/uptime" }
    Timer {
        running: root.visible
        triggeredOnStart: true
        interval: 60000
        repeat: true
        onTriggered: {
            uptimeFile.reload();
            const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60);
            const days = Math.floor(minutes / 1440), hours = Math.floor(minutes / 60) % 24;
            root.uptime = days ? `${days}d ${hours}h` : hours ? `${hours}h ${minutes % 60}m` : `${minutes}m`;
        }
    }

    function flip(which) {
        if (which === "sound")
            Audio.toggleMute(Audio.output);
        else if (which === "wifi")
            Networking.wifiEnabled = !Networking.wifiEnabled;
        else
            Connectivity.bt.enabled = !Connectivity.bt.enabled;
    }

    // The icon toggles it. The label opens its detail view or, if it has none, toggles too.
    component Toggle: Rectangle {
        id: toggle
        property string name
        property string note: ""
        property string icon
        property bool available: true
        property bool on
        property string window: ""
        signal toggled

        width: 177
        height: 44
        enabled: available
        color: "transparent"
        border { width: 1; color: on ? Theme.highlight : Theme.track }
        Button {
            id: left
            x: 1; y: 1
            width: 40; height: 42
            active: !toggle.window && right.hovered
            onClicked: toggle.toggled()
            Icon {
                anchors.centerIn: parent
                name: toggle.icon
                color: toggle.on ? Theme.highlight : toggle.available ? Theme.muted : Theme.faint
            }
        }
        Button {
            id: right
            x: 41; y: 1
            width: parent.width - 42; height: 42
            active: !toggle.window && left.hovered
            onClicked: toggle.window ? root.detail = toggle.window : toggle.toggled()
            Label { id: label; x: 6; height: parent.height; text: toggle.name; color: toggle.available ? Theme.ink : Theme.faint }
            Label {
                anchors { left: label.right; leftMargin: 16; right: parent.right; rightMargin: 12 }
                height: parent.height
                horizontalAlignment: Text.AlignRight
                text: toggle.note
                color: Theme.faint
            }
        }
        Rectangle { visible: toggle.window !== ""; x: 41; y: 1; width: 1; height: 42; color: Theme.track }
    }

    component Option: Button {
        id: option
        property string name
        property string note: ""
        property bool selected
        property int indent: 18
        width: parent.width
        height: 32
        Label { id: note; anchors.right: parent.right; anchors.rightMargin: option.selected ? 38 : 18; height: 32; text: option.note; color: Theme.faint }
        Label { x: option.indent; width: note.x - x - 12; height: 32; text: option.name }
        Rectangle {
            visible: option.selected
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 8; height: 8
            color: Theme.highlight
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.base, 0.92)
        id: background
        focus: true
        transform: SlideIn { shown: root.visible; dx: 24 }
        Keys.onEscapePressed: root.detail ? root.detail = "" : UiState.close()

        Rectangle { width: 1; height: parent.height; color: Theme.focusLine; z: 1 }

        Column {
            id: controls
            width: parent.width

            Item {
                x: 18
                width: parent.width - 36
                height: 44
                Label {
                    height: parent.height
                    text: actions.hovered ? I18n.t(actions.hovered) : I18n.t("up") + " " + root.uptime
                    color: Theme.muted
                }
                Row {
                    id: actions
                    property string hovered
                    anchors { right: parent.right; rightMargin: -12 }
                    Repeater {
                        model: [
                            ["reload", "reload", () => Session.reload()],
                            ["sliders", "settings", () => UiState.openSettings()],
                            ["power", "session", () => UiState.open("session", UiState.monitor)]
                        ]
                        Button {
                            required property var modelData
                            width: 44; height: 44
                            onHoveredChanged: actions.hovered = hovered ? modelData[1] : ""
                            onClicked: modelData[2]()
                            Icon { anchors.centerIn: parent; name: modelData[0]; color: Theme.muted }
                        }
                    }
                }
            }
            Column {
                x: 18
                width: parent.width - 36
                LevelRow { icon: "sun"; clickable: false; value: Brightness.value; onMoved: v => Brightness.set(v) }
                LevelRow {
                    icon: root.muted ? "muted" : "speaker"
                    off: root.muted
                    value: Math.round((Audio.output?.audio?.volume ?? 0) * 100)
                    onMoved: v => Audio.set(Audio.output, v)
                    onTapped: Audio.toggleMute(Audio.output)
                }
            }
            Item { width: 1; height: 10 }
            Flow {
                x: 19
                width: 362
                spacing: 8
                Toggle {
                    width: parent.width
                    name: I18n.t("sound")
                    note: Audio.name(Audio.output)
                    icon: root.muted ? "muted" : "speaker"
                    window: "sound"
                    on: !root.muted
                    onToggled: root.flip("sound")
                }
                Toggle {
                    name: I18n.t("wifi")
                    icon: "wifi"
                    window: "wifi"
                    available: !!Connectivity.adapter
                    on: available && Networking.wifiEnabled
                    onToggled: root.flip("wifi")
                }
                Toggle {
                    name: I18n.t("bluetooth")
                    icon: "bluetooth"
                    window: "bluetooth"
                    available: !!Connectivity.bt
                    on: Connectivity.bt?.enabled ?? false
                    onToggled: root.flip("bluetooth")
                }
                Toggle {
                    name: I18n.t("do not disturb")
                    icon: "bellOff"
                    on: Settings.doNotDisturb
                    onToggled: Settings.doNotDisturb = !Settings.doNotDisturb
                }
                Toggle {
                    name: I18n.t("night light")
                    icon: "moon"
                    on: Connectivity.nightLight
                    onToggled: Connectivity.nightLight = !Connectivity.nightLight
                }
                Toggle {
                    name: I18n.t("caffeine")
                    icon: "cup"
                    on: Connectivity.caffeine
                    onToggled: Connectivity.caffeine = !Connectivity.caffeine
                }
                Toggle {
                    readonly property var modes: [
                        { mode: PowerProfile.PowerSaver, name: "saver", icon: "leaf" },
                        { mode: PowerProfile.Balanced, name: "balanced", icon: "scales" },
                        { mode: PowerProfile.Performance, name: "performance", icon: "bolt" }
                    ].slice(0, PowerProfiles.hasPerformanceProfile ? 3 : 2)
                    readonly property int which: Math.max(0, modes.findIndex(m => m.mode === PowerProfiles.profile))
                    name: I18n.t(modes[which].name)
                    icon: modes[which].icon
                    on: PowerProfiles.profile !== PowerProfile.Balanced
                    onToggled: PowerProfiles.profile = modes[(which + 1) % modes.length].mode
                }
            }
            Item { width: 1; height: 14 }
            Divider { color: Theme.track }
            NowPlaying { width: parent.width }

            Item {
                width: parent.width
                height: 48
                Label { x: 18; height: 48; text: I18n.t("notifications"); font.bold: true }
                Label {
                    visible: Notifications.entries.length > 0
                    anchors { right: parent.right; rightMargin: 18 }
                    height: 48
                    text: I18n.t("clear all")
                    color: clearArea.containsMouse ? Theme.ink : Theme.muted
                    MouseArea { id: clearArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notifications.clearAll() }
                }
            }
            Divider { color: Theme.track }
        }

        NotificationList {
            anchors { top: controls.bottom; bottom: footer.top; left: parent.left; right: parent.right }
            clip: true
            notifications: Notifications.grouped
        }
        Label {
            visible: Notifications.entries.length === 0 && !leaving.running
            Timer { id: leaving; interval: 200 }
            Connections { target: Notifications; function onEntriesChanged() { leaving.restart(); } }
            anchors.top: controls.bottom
            x: 18; height: 48
            text: I18n.t("Nothing new")
            color: Theme.muted
        }
        Column {
            id: footer
            anchors.bottom: parent.bottom
            width: parent.width
            Divider { color: Theme.track }
            Calendar { id: calendar; width: parent.width }
        }

        Rectangle {
            visible: root.detail !== ""
            anchors.fill: parent
            z: 2
            color: Qt.alpha(Theme.base, 0.8)
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.detail = ""
                onWheel: e => e.accepted = true
            }
            Rectangle {
                x: 19; y: 88
                width: 362
                height: 50 + 11 * 32 + 8
                color: Theme.base
                border { width: 1; color: Theme.focusLine }
                MouseArea { anchors.fill: parent }

                Icon { x: 18; y: 17; name: root.detail !== "sound" ? root.detail : root.muted ? "muted" : "speaker"; color: root.detailOn ? Theme.highlight : Theme.muted }
                Label { x: 46; y: 1; height: 48; text: root.detail ? I18n.t(root.detail) : ""; font.bold: true }
                Switch {
                    anchors { right: parent.right; rightMargin: 56 }
                    y: 15
                    on: root.detailOn
                    onToggled: root.flip(root.detail)
                }
                Button {
                    anchors { right: parent.right; rightMargin: 9 }
                    y: 9; width: 32; height: 32
                    onClicked: root.detail = ""
                    Icon { anchors.centerIn: parent; name: "cross" }
                }
                Rectangle { x: 1; y: 49; width: parent.width - 2; height: 1; color: Theme.line }

                Flickable {
                    x: 1; y: 54
                    width: parent.width - 2
                    height: 11 * 32
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentHeight: rows.height
                    Column {
                        id: rows
                        width: parent.width
                        Item { visible: sound.visible; width: 1; height: 8 }
                        SoundPanel { id: sound; visible: root.detail === "sound"; width: parent.width; margin: 17 }
                        WifiList {
                            width: parent.width
                            visible: root.detail === "wifi" && root.detailOn
                            onAskingChanged: if (!asking) background.forceActiveFocus()
                        }
                        Repeater {
                            model: root.detail === "bluetooth" && root.detailOn ? Connectivity.devices : []
                            Option {
                                required property var modelData
                                name: modelData.name
                                note: modelData.pairing ? I18n.t("pairing") : modelData.connected && modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%"
                                    : modelData.paired ? "" : I18n.t("pair")
                                selected: modelData.connected
                                onClicked: {
                                    if (!modelData.paired)
                                        modelData.pair();
                                    else if (modelData.connected)
                                        modelData.disconnect();
                                    else
                                        modelData.connect();
                                }
                            }
                        }
                        Label {
                            visible: root.detail !== "sound" && !root.detailOn || root.detail === "bluetooth" && Connectivity.devices.length === 0
                            x: 18; height: 32
                            text: root.detailOn ? I18n.t("Searching…") : I18n.t("off")
                            color: Theme.muted
                        }
                    }
                }
            }
        }
    }
}
