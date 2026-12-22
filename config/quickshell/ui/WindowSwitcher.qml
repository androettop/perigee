import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    readonly property int count: Switcher.windows.length
    readonly property int gap: 8
    readonly property int caption: 36
    // The fewest rows that keep the cards at full size; past that, the biggest cards that fit.
    readonly property var layout: {
        const maxWidth = (screen?.width ?? 0) * 0.8, maxHeight = (screen?.height ?? 0) * 0.8;
        let best = { columns: 1, card: 0 };
        for (let columns = count; columns > 0; columns--) {
            const rows = Math.ceil(count / columns);
            const byHeight = ((maxHeight / rows) - gap - caption) * 16 / 9;
            const card = Math.floor(Math.min(320, maxWidth / columns - gap, byHeight));
            if (card > best.card)
                best = { columns, card };
        }
        return best;
    }
    property var mouse: null // last position: the cards may appear under a still pointer

    implicitWidth: grid.width + 32
    implicitHeight: grid.height + 32
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-windows"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: mouse = null

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border { width: 1; color: Theme.focusLine }
        focus: true
        Keys.onPressed: e => {
            e.accepted = true;
            if (e.key === Qt.Key_Escape)
                UiState.close();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
                Switcher.choose();
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab)
                Switcher.move(1);
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab)
                Switcher.move(-1);
            else if (e.key === Qt.Key_Down && Switcher.index + root.layout.columns < root.count)
                Switcher.move(root.layout.columns);
            else if (e.key === Qt.Key_Up && Switcher.index >= root.layout.columns)
                Switcher.move(-root.layout.columns);
        }

        Grid {
            id: grid
            anchors.centerIn: parent
            columns: root.layout.columns
            spacing: root.gap
            Repeater {
                model: root.visible ? Switcher.windows : []
                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool selected: Switcher.index === index
                    width: root.layout.card
                    height: Math.round(width * 9 / 16) + root.caption
                    color: selected ? Theme.selection : "transparent"
                    border { width: 1; color: selected ? Theme.highlight : Theme.track }

                    Item {
                        id: frame
                        x: 8; y: 8
                        width: parent.width - 16
                        height: parent.height - root.caption - 8
                        Rectangle { // dark windows need an edge
                            anchors { fill: preview; margins: -1 }
                            color: "transparent"
                            border { width: 1; color: Theme.line }
                        }
                        ScreencopyView {
                            id: preview
                            readonly property real fit: Math.min(1, frame.width / card.modelData.width, frame.height / card.modelData.height)
                            anchors.centerIn: parent
                            width: Math.round(card.modelData.width * fit)
                            height: Math.round(card.modelData.height * fit)
                            captureSource: card.modelData.source
                            live: card.selected // the rest keep their first frame
                        }
                    }
                    AppIcon {
                        id: icon
                        x: 10
                        anchors { bottom: parent.bottom; bottomMargin: 10 }
                        app: card.modelData.app
                        fallback: "window"
                    }
                    Label {
                        anchors { left: icon.right; leftMargin: 8; right: workspace.left; rightMargin: 8; bottom: parent.bottom }
                        height: root.caption
                        text: card.modelData.title
                        color: card.selected ? Theme.ink : Theme.muted
                    }
                    Label {
                        id: workspace
                        anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom }
                        height: root.caption
                        text: card.modelData.workspace
                        color: Theme.faint
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: e => {
                            const p = mapToItem(null, e.x, e.y);
                            if (root.mouse && (p.x !== root.mouse.x || p.y !== root.mouse.y))
                                Switcher.steps = card.index;
                            root.mouse = p;
                        }
                        onClicked: Switcher.choose(card.index)
                    }
                }
            }
        }
    }
}
