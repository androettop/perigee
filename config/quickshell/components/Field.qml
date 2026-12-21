import QtQuick
import qs.services

Rectangle {
    id: root
    property string value
    property string placeholder: ""
    property var valid: s => true
    signal accepted(string text)

    implicitHeight: 34
    color: "transparent"
    border { width: 1; color: !valid(input.text) ? Theme.highlight : input.activeFocus ? Theme.focusLine : Theme.track }
    onValueChanged: input.text = value
    Label { visible: input.text === ""; x: 12; height: 34; text: root.placeholder; color: Theme.faint }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        text: root.value
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.ink
        selectionColor: Theme.focusLine
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        onTextEdited: if (root.valid(text)) root.accepted(text)
    }
}
