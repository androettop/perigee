import QtQuick
import Quickshell
import qs.components
import qs.services

PopupWindow {
    id: root
    property Item item
    property var menuRoot
    property var path: []

    anchor { item: root.item; edges: Edges.Bottom | Edges.Left; gravity: Edges.Bottom | Edges.Right }
    implicitWidth: 260
    implicitHeight: entries.height + 14
    color: "transparent"
    grabFocus: true
    onVisibleChanged: path = []

    // One per level: releasing a parent menu destroys its submenus.
    QsMenuOpener { id: level0; menu: root.menuRoot }
    QsMenuOpener { id: level1; menu: root.path[0] ?? null }
    QsMenuOpener { id: level2; menu: root.path[1] ?? null }
    readonly property var open: [level0, level1, level2][path.length]

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border { width: 1; color: Theme.line }
        Column {
            id: entries
            x: 1; y: 7
            width: parent.width - 2
            Button {
                visible: root.path.length > 0
                width: parent.width
                height: 30
                onClicked: root.path = root.path.slice(0, -1)
                Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; name: "left" }
                Label { x: 34; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("back"); color: Theme.muted }
            }
            Repeater {
                model: root.open.children
                Button {
                    id: entry
                    required property var modelData
                    readonly property bool divider: modelData.isSeparator
                    width: entries.width
                    height: divider ? 13 : 30
                    enabled: !divider && modelData.enabled
                    onClicked: {
                        if (modelData.hasChildren && root.path.length < 2) {
                            root.path = [...root.path, modelData];
                        } else {
                            modelData.triggered();
                            root.visible = false;
                        }
                    }
                    Rectangle { visible: entry.divider; y: 6; width: parent.width; height: 1; color: Theme.line }
                    Rectangle {
                        visible: entry.modelData.checkState === Qt.Checked
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        width: 8; height: 8
                        color: Theme.highlight
                    }
                    Label {
                        x: 34
                        width: parent.width - 60
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.divider ? "" : entry.modelData.text.replace(/_(?=\w)/, "").replace(/&(?=\w)/, "")
                        color: entry.enabled ? Theme.ink : Theme.faint
                    }
                    Icon {
                        visible: entry.modelData.hasChildren
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        name: "right"
                    }
                }
            }
        }
    }
}
