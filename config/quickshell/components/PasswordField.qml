import QtQuick
import qs.services

Rectangle {
    id: root
    property alias text: input.text
    property bool busy: false
    property bool plain: false
    property string placeholder: I18n.t("password")
    signal submitted(string text)
    signal cancelled

    function reject() {
        input.text = "";
        input.forceActiveFocus();
        if (Settings.animations)
            shake.restart();
    }
    function grabFocus() {
        input.forceActiveFocus();
    }

    implicitWidth: 320
    implicitHeight: 44
    color: Qt.alpha(Theme.base, 0.85)
    border { width: 1; color: busy ? Theme.track : Theme.highlight }
    transform: Translate { id: side }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: side; property: "x"; to: -8; duration: 40 }
        NumberAnimation { target: side; property: "x"; to: 7; duration: 60 }
        NumberAnimation { target: side; property: "x"; to: -4; duration: 60 }
        NumberAnimation { target: side; property: "x"; to: 0; duration: 50 }
    }
    Label { visible: input.text === ""; x: root.busy ? 16 : 32; height: parent.height; text: root.busy ? I18n.t("checking…") : root.placeholder; color: Theme.faint }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
        focus: true
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        readOnly: root.busy
        echoMode: root.plain ? TextInput.Normal : TextInput.Password
        passwordCharacter: "▪"
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        color: Theme.ink
        opacity: root.busy ? 0.5 : 1
        selectionColor: Theme.focusLine
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.letterSpacing: root.plain ? 0 : 3
        cursorDelegate: Rectangle { width: 8; color: Theme.ink; opacity: 0.85; visible: input.activeFocus && !root.busy }
        onAccepted: if (text && !root.busy) root.submitted(text)
        Keys.onEscapePressed: {
            text = "";
            root.cancelled();
        }
    }
}
