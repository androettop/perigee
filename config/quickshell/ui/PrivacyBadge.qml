import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.components
import qs.services

// Shown only while something uses the microphone, the camera or the screen.
HoverDetail {
    id: root
    implicitWidth: icons.width + 16
    detailWidth: 340

    Row {
        id: icons
        anchors.centerIn: parent
        spacing: 8
        Repeater {
            model: Privacy.kinds
            Icon {
                required property string modelData
                readonly property bool off: modelData === "microphone" && Privacy.muted
                visible: Privacy[modelData].length > 0
                name: off ? "microphoneOff" : modelData
                color: off ? Theme.muted : Theme.hot
            }
        }
    }

    function lasting(start) {
        const m = Math.floor((Date.now() - start) / 60000), h = Math.floor(m / 60);
        return m < 1 ? I18n.t("less than a minute") : h ? h + " h " + m % 60 + " min" : m + " min";
    }

    detail: Column {
        id: list
        Label { height: 30; text: I18n.t("In use right now"); font.bold: true }
        Repeater {
            model: Privacy.kinds
            Column {
                id: use
                required property string modelData
                readonly property var programs: Privacy[modelData]
                readonly property string device: modelData === "microphone" ? Audio.name(Privacy.input) : modelData === "camera" ? Privacy.cameraName : Privacy.shared?.name ?? ""
                visible: programs.length > 0
                width: list.width
                bottomPadding: 6

                Repeater {
                    model: use.programs.length // a number, so that nothing is rebuilt under the pointer
                    Button {
                        id: program
                        required property int index
                        readonly property var app: use.programs[index] ?? null
                        x: -8
                        width: use.width + 16
                        height: 50
                        onClicked: {
                            root.close();
                            Privacy.windowOf(app)?.activate();
                        }
                        Icon { x: 8; y: 8; name: use.modelData; color: Theme.hot }
                        Label { x: 34; y: 2; width: time.x - x - 8; height: 24; text: program.app?.name ?? "" }
                        Label { id: time; anchors { right: parent.right; rightMargin: 8 } y: 2; height: 24; text: root.lasting(Privacy.since[use.modelData] ?? Date.now()); color: Theme.muted }
                        Label { x: 34; y: 24; width: parent.width - x - 8; height: 22; text: [I18n.t(use.modelData), use.device].filter(t => t).join(" · "); color: Theme.muted }
                    }
                }
                Loader {
                    width: parent.width
                    active: use.visible
                    sourceComponent: use.modelData === "microphone" ? microphone : preview
                    onLoaded: if (use.modelData !== "microphone") item.source = Qt.binding(() => use.modelData === "screen" ? Privacy.shared?.source ?? null : Privacy.windowOf(use.programs[0]))
                }
            }
        }
    }

    Component {
        id: microphone
        Item {
            height: 40
            PwNodePeakMonitor { id: meter; node: Privacy.input; enabled: !!Privacy.input?.audio && !Privacy.muted }
            Rectangle {
                visible: !!Privacy.input?.audio // Quickshell cannot measure the virtual ones
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                width: button.x - x - 14
                height: 6
                color: Theme.track
                Rectangle {
                    // Speech is far below the maximum: the root makes it visible
                    width: Privacy.muted ? 0 : parent.width * Math.min(1, Math.sqrt(meter.peak))
                    height: 6
                    color: Theme.highlight
                }
            }
            Button {
                id: button
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 104
                height: 30
                border { width: 1; color: Privacy.muted ? Theme.highlight : Theme.line }
                onClicked: Privacy.toggleMute()
                Label { anchors.centerIn: parent; text: I18n.t(Privacy.muted ? "unmute" : "mute"); color: Privacy.muted ? Theme.ink : Theme.muted }
            }
        }
    }
    // What is being shared, or the window that has the camera: only one program at a time can read most cameras
    Component {
        id: preview
        Item {
            property var source
            visible: !!source
            height: visible ? 158 : 0
            Rectangle {
                anchors { fill: view; margins: -1 }
                color: "transparent"
                border { width: 1; color: Theme.line }
            }
            ScreencopyView {
                id: view
                x: 26
                y: 4
                constraintSize: Qt.size(parent.width - 26, 148)
                captureSource: parent.source
                live: true
            }
        }
    }
}
