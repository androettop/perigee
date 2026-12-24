import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    readonly property bool isClipboard: Search.inClipboard
    readonly property bool isApps: !Search.inClipboard && !Search.inHelp && !Search.inCommands && !Search.inExit && !Search.inEmojis
    readonly property bool alignRight: isClipboard || Search.inHelp
    readonly property int limit: Search.inHelp ? 828 : Search.inCommands ? 576 : 432
    property var mouse: null // last position: the list may appear under a still pointer
    readonly property int listHeight: {
        let a = 0;
        for (const r of Search.results) {
            a += r.image ? 52 : 36;
            if (a >= limit)
                return limit;
        }
        return Math.max(a, 36);
    }

    anchors { top: true; left: true }
    exclusiveZone: 0
    implicitWidth: 560
    implicitHeight: listHeight + 16 + 42
    color: Theme.base
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-launcher"

    Connections {
        target: Search
        function onResultsChanged() {
            root.mouse = null;
        }
    }

    contentItem.transform: SlideIn { shown: root.visible; dy: -10 }

    ListView {
        id: entries
        y: 8
        width: parent.width - 1
        height: root.listHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Search.results
        currentIndex: Search.index
        highlightMoveDuration: 0
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

        delegate: Rectangle {
            id: entry
            required property var modelData
            required property int index
            width: entries.width
            height: modelData.image ? 52 : 36
            color: index === Search.index ? Theme.selection : "transparent"

            Row {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 12
                Rectangle {
                    visible: !!entry.modelData.color
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14
                    height: 14
                    color: entry.modelData.color ?? "transparent"
                }
                ClipThumbnail {
                    visible: !!entry.modelData.image
                    anchors.verticalCenter: parent.verticalCenter
                    clipId: entry.modelData.image ? entry.modelData.id : ""
                }
                Label { visible: Search.inEmojis; height: parent.height; width: 24; text: entry.modelData.emoji ?? "" }
                Item {
                    visible: root.isApps
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    Image {
                        id: picture
                        anchors.fill: parent
                        sourceSize: Qt.size(36, 36)
                        source: root.isApps && entry.modelData.app ? Quickshell.iconPath(entry.modelData.app.icon, true) : ""
                    }
                    Icon { visible: picture.status !== Image.Ready; anchors.centerIn: parent; name: entry.modelData.icon ?? "window" }
                }
                Icon { visible: Search.inExit; anchors.verticalCenter: parent.verticalCenter; name: entry.modelData.icon ?? "" }
                Label {
                    visible: Search.inCommands
                    height: parent.height
                    width: 36
                    textFormat: Text.StyledText
                    text: root.highlight(entry.modelData.short ?? "", true)
                }
                Label {
                    height: parent.height
                    width: root.alignRight ? parent.width - x - detail.width - 12 : Search.inCommands ? 120 : Search.inEmojis ? parent.width - x : 158
                    textFormat: Text.StyledText
                    text: root.highlight(entry.modelData.name, Search.inCommands)
                }
                Label {
                    visible: !root.alignRight && !Search.inEmojis
                    height: parent.height
                    width: parent.width - x
                    text: entry.modelData.detail ?? ""
                    color: Theme.muted
                }
                Label {
                    id: detail
                    visible: root.alignRight
                    height: parent.height
                    text: entry.modelData.detail ?? ""
                    color: root.isClipboard ? Theme.faint : Theme.muted
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: e => {
                    const p = mapToItem(null, e.x, e.y);
                    if (root.mouse && (p.x !== root.mouse.x || p.y !== root.mouse.y))
                        Search.index = entry.index;
                    root.mouse = p;
                }
                onClicked: Search.accept(entry.index)
            }
        }
    }
    Label {
        visible: Search.results.length === 0
        x: 14; y: 8; height: 36
        text: root.isClipboard && !Search.text ? I18n.t("Nothing copied yet") : Search.inCommands ? I18n.t("No such command") : I18n.t("No results")
        color: Theme.muted
    }

    Rectangle { y: root.listHeight + 16; width: parent.width - 1; height: 1; color: Theme.line }
    KeyHints {
        x: 14
        y: root.listHeight + 17 + (40 - height) / 2
        keys: root.isClipboard ? [["enter", "copy"], ["del", "delete"], ["esc", "close"]]
            : Search.inHelp ? [["esc", "close"]]
            : Search.inExit ? [["enter", "choose"], ["esc", "close"]]
            : Search.inEmojis || Search.current?.copy ? [["enter", "copy"], ["esc", "close"]]
            : [["tab", "complete"], ["enter", "open"], ["esc", "close"]]
    }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.focusLine }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.focusLine }

    function highlight(s, onlyStart) {
        const escape = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const q = Search.normalized(Search.text), i = q ? Search.normalized(s).indexOf(q) : -1;
        if (i < 0 || (onlyStart && i > 0))
            return escape(s);
        return escape(s.slice(0, i)) + `<b><font color="${Theme.highlight}">` + escape(s.slice(i, i + q.length)) + "</font></b>" + escape(s.slice(i + q.length));
    }
}
