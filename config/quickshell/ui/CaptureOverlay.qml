import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    readonly property bool withPrompt: Capture.focused === screen?.name
    readonly property bool video: Capture.action === "video"
    readonly property bool photo: Capture.action === "photo"
    readonly property bool editing: Capture.editing?.screen === screen?.name
    property var from: null
    readonly property rect chosen: {
        if (Capture.editing)
            return Qt.rect(0, 0, 0, 0);
        const p = Qt.point(area.mouseX, area.mouseY);
        if (Capture.mode === "region") {
            if (!from)
                return Qt.rect(0, 0, 0, 0);
            const x = Math.max(0, Math.min(from.x, p.x)), y = Math.max(0, Math.min(from.y, p.y));
            return Qt.rect(x, y, Math.min(width, Math.max(from.x, p.x)) - x, Math.min(height, Math.max(from.y, p.y)) - y);
        }
        if (!area.containsMouse && !(Capture.mode === "screen" && withPrompt))
            return Qt.rect(0, 0, 0, 0);
        if (Capture.mode === "screen")
            return Qt.rect(0, 0, width, height);
        const v = Capture.windows.map(v => ({ x: v.x - screen.x, y: v.y - screen.y, w: v.w, h: v.h }))
            .find(v => p.x >= v.x && p.y >= v.y && p.x < v.x + v.w && p.y < v.y + v.h);
        if (!v)
            return Qt.rect(0, 0, 0, 0);
        const x = Math.max(0, v.x), y = Math.max(0, v.y);
        return Qt.rect(x, y, Math.min(width, v.x + v.w) - x, Math.min(height, v.y + v.h) - y);
    }

    visible: Capture.active
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-capture"
    WlrLayershell.keyboardFocus: visible && (Capture.editing ? editing : withPrompt) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: from = null

    // "chosen" is a live reference that changes when the drag ends.
    function snapshot() {
        return Qt.rect(chosen.x, chosen.y, chosen.width, chosen.height);
    }
    function confirm(r) {
        if (r.width > 4 && r.height > 4)
            Capture.confirm(screen, r, devicePixelRatio);
    }

    Image {
        anchors.fill: parent
        source: Capture.active ? "file://" + Capture.frozen(root.screen.name) : ""
        cache: false
    }

    component Shade: Rectangle { color: Qt.alpha(Theme.base, 0.62) }
    Shade { width: parent.width; height: root.chosen.y }
    Shade { y: root.chosen.y; width: root.chosen.x; height: root.chosen.height }
    Shade { x: root.chosen.x + root.chosen.width; y: root.chosen.y; width: parent.width - x; height: root.chosen.height }
    Shade { y: root.chosen.y + root.chosen.height; width: parent.width; height: parent.height - y }

    Rectangle {
        visible: root.chosen.width > 0
        x: root.chosen.x - (Capture.mode === "screen" ? 0 : 1)
        y: root.chosen.y - (Capture.mode === "screen" ? 0 : 1)
        width: root.chosen.width + (Capture.mode === "screen" ? 0 : 2)
        height: root.chosen.height + (Capture.mode === "screen" ? 0 : 2)
        color: "transparent"
        border { width: 1; color: Theme.highlight }
    }
    Rectangle {
        visible: Capture.mode !== "screen" && root.chosen.width > 0
        x: Math.min(root.chosen.x, parent.width - width)
        y: root.chosen.y + root.chosen.height + 34 < parent.height ? root.chosen.y + root.chosen.height + 6 : root.chosen.y + root.chosen.height - height - 6
        width: size.implicitWidth + 16
        height: 26
        color: Theme.base
        Label { id: size; anchors.centerIn: parent; text: Math.round(root.chosen.width * root.devicePixelRatio) + " x " + Math.round(root.chosen.height * root.devicePixelRatio) }
    }

    MouseArea {
        id: area
        visible: !Capture.editing
        anchors.fill: parent
        hoverEnabled: true
        focus: !Capture.editing
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Capture.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor
        onPressed: e => {
            if (e.button === Qt.RightButton)
                Capture.cancel();
            else if (Capture.mode === "region")
                root.from = Qt.point(e.x, e.y);
        }
        onReleased: e => {
            if (e.button !== Qt.LeftButton)
                return;
            const r = root.snapshot();
            root.from = null;
            root.confirm(r);
        }
        Keys.onPressed: e => {
            e.accepted = true;
            if (e.key === Qt.Key_Escape)
                Capture.cancel();
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right)
                Capture.nextMode(1);
            else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left)
                Capture.nextMode(-1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
                root.confirm(Capture.mode === "window" ? root.snapshot() : Qt.rect(0, 0, root.width, root.height));
            else if (e.key === Qt.Key_A && root.video)
                root.nextAudio();
            else if (e.key === Qt.Key_G && root.photo)
                Settings.saveScreenshots = !Settings.saveScreenshots;
            else if (e.key === Qt.Key_D && root.photo)
                Settings.editScreenshots = !Settings.editScreenshots;
        }
    }
    Loader {
        anchors.fill: parent
        active: root.visible && root.editing
        focus: active
        sourceComponent: CaptureEditor { screen: root.screen }
    }
    function nextAudio() {
        const l = ["no", "system", "microphone"];
        Settings.recordAudio = l[(l.indexOf(Settings.recordAudio) + 1) % 3];
    }

    Rectangle {
        visible: root.withPrompt && !root.from && !Capture.editing
        width: parent.width
        height: Theme.barHeight
        color: Theme.base
        MouseArea { anchors.fill: parent }
        Row {
            x: 14
            height: parent.height
            Label { height: parent.height; text: ":"; color: Theme.highlight; font.bold: true }
            Label { height: parent.height; text: root.video ? "r" : root.photo ? "s" : "ocr"; color: Theme.muted; rightPadding: 16 }
            Repeater {
                model: Capture.modes
                Rectangle {
                    id: mode
                    required property string modelData
                    readonly property bool selected: Capture.mode === modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: label.implicitWidth + 16
                    height: 22
                    color: selected ? Theme.highlight : "transparent"
                    Label { id: label; anchors.centerIn: parent; text: I18n.t(mode.modelData); font.bold: mode.selected; color: mode.selected ? Theme.base : Theme.ink }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Capture.mode = mode.modelData }
                }
            }
            Label {
                height: parent.height
                leftPadding: 26
                color: Theme.faint
                text: I18n.t({ region: "drag to select", window: "click a window", screen: "click a screen" }[Capture.mode])
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 22
            MouseArea {
                visible: root.photo
                width: draw.width; height: draw.height
                cursorShape: Qt.PointingHandCursor
                onClicked: Settings.editScreenshots = !Settings.editScreenshots
                KeyHints { id: draw; keys: [["d", Settings.editScreenshots ? "draw first" : "as it is"]] }
            }
            MouseArea {
                visible: root.video || root.photo
                width: option.width; height: option.height
                cursorShape: Qt.PointingHandCursor
                onClicked: root.video ? root.nextAudio() : Settings.saveScreenshots = !Settings.saveScreenshots
                KeyHints {
                    id: option
                    keys: [root.video ? ["a", { no: "no audio", system: "system audio", microphone: "microphone" }[Settings.recordAudio]]
                        : ["g", Settings.saveScreenshots ? "copy and save" : "copy only"]]
                }
            }
            KeyHints { keys: [["tab", "mode"], ["enter", Capture.mode === "window" ? "choose" : "whole screen"], ["esc", "cancel"]] }
        }
    }
}
