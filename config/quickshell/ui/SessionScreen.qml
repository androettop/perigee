import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

// Covers every screen; the choices show on the one it was opened from.
PanelWindow {
    id: root
    property bool main
    property int current: 0

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-session"
    WlrLayershell.keyboardFocus: visible && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: current = 0

    function choose(i) {
        UiState.close();
        Search.exits[i].run();
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.base, 0.9)
        focus: true
        Keys.onEscapePressed: UiState.close()
        Keys.onLeftPressed: root.current = (root.current + Search.exits.length - 1) % Search.exits.length
        Keys.onRightPressed: root.current = (root.current + 1) % Search.exits.length
        Keys.onReturnPressed: root.choose(root.current)

        MouseArea { anchors.fill: parent; onClicked: UiState.close() }

        Row {
            visible: root.main
            anchors.centerIn: parent
            spacing: 12
            Repeater {
                model: Search.exits
                Button {
                    id: choice
                    required property var modelData
                    required property int index
                    width: 148; height: 128
                    active: root.current === index
                    border { width: 1; color: active ? Theme.highlight : Theme.track }
                    onHoveredChanged: if (hovered) root.current = index
                    onClicked: root.choose(index)
                    Icon {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 34 }
                        scale: 2
                        name: choice.modelData.icon
                        color: choice.active ? Theme.highlight : Theme.muted
                    }
                    Label {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
                        text: choice.modelData.name
                    }
                }
            }
        }
    }
}
