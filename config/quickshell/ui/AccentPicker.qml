import QtQuick
import qs.components
import qs.services

Column {
    id: root
    property bool withField: false // the theme panel gets no keyboard input, so typing a color is optional
    width: 360
    spacing: 8

    component Preview: Button {
        id: sample
        property int which
        readonly property var item: Theme.accents[which]
        height: 36
        border { width: 1; color: Theme.accentIndex === which ? Theme.highlight : Theme.line }
        onClicked: Theme.chooseAccent(item)
        Rectangle { x: 11; y: 11; width: 14; height: 14; color: sample.item.color }
        Label { x: 34; height: 36; text: I18n.t(sample.item.name) }
    }

    Grid {
        columns: 3
        spacing: 8
        Repeater {
            model: 6
            Preview { required property int index; which: index; width: index % 3 === 1 ? 122 : 111 }
        }
    }
    Row {
        spacing: 8
        Preview { which: 6; width: 176 }
        Preview {
            which: 7
            width: 176
            Label { visible: !root.withField; anchors { right: parent.right; rightMargin: 11 } height: 36; text: Theme.customAccent; color: Theme.faint }
        }
        Field {
            visible: root.withField
            width: 100
            height: 36
            value: Theme.customAccent
            valid: s => /^#[0-9a-f]{6}$/i.test(s)
            onAccepted: s => Theme.paint(s.toLowerCase())
        }
    }

    ColorGrid {
        selected: Theme.accentMode === "custom" ? Theme.customAccent : ""
        onPicked: c => Theme.paint(c)
    }
}
