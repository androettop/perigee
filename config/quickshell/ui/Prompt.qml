import QtQuick
import qs.components
import qs.services

Item {
    id: root
    Row {
        anchors.verticalCenter: parent.verticalCenter
        Label { text: ":"; color: Theme.highlight; font.bold: true }
        Label { visible: !Search.inCommands; text: UiState.prompt; color: UiState.panel === "theme" ? Theme.ink : Theme.muted }
        Item { visible: !Search.inCommands; width: 9; height: 1 }
        TextInput {
            id: field
            width: 440
            focus: true
            color: Theme.ink
            selectionColor: Theme.focusLine
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            readOnly: UiState.panel === "theme"
            cursorVisible: !readOnly
            clip: true
            cursorDelegate: Rectangle { width: 8; color: Theme.ink; opacity: 0.85; visible: !field.readOnly }
            text: Search.text
            onTextEdited: Search.text = text
            Component.onCompleted: forceActiveFocus()

            Keys.onPressed: e => {
                e.accepted = true;
                const ctrl = e.modifiers & Qt.ControlModifier;
                if (UiState.panel === "theme")
                    return ThemeKeys.key(e);
                if (e.key === Qt.Key_Escape)
                    UiState.close();
                else if (e.key === Qt.Key_Down || (ctrl && (e.key === Qt.Key_N || e.key === Qt.Key_J)))
                    Search.move(1);
                else if (e.key === Qt.Key_Up || (ctrl && (e.key === Qt.Key_P || e.key === Qt.Key_K)))
                    Search.move(-1);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
                    Search.accept();
                else if (e.key === Qt.Key_Backspace && field.text === "") {
                    if (!Search.inCommands)
                        Search.popPrompt();
                } else if (e.key === Qt.Key_Space && Search.inCommands)
                    Search.openOnSpace();
                else if (e.key === Qt.Key_Delete && Search.inClipboard)
                    Search.remove();
                else if (e.key === Qt.Key_Tab) {
                    if (!Search.inClipboard && !Search.inHelp && Search.current)
                        Search.text = Search.current.name;
                } else
                    e.accepted = false;
            }
        }
    }
}
