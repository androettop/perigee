import QtQuick
import Quickshell
import qs.services

// The list floats over the window and opens upwards if it does not fit below. Long lists get a search field.
Rectangle {
    id: root
    property var options: []
    property var value
    property string text: options.find(o => o.value === value)?.name ?? ""
    property bool open: false
    signal chosen(var value)
    readonly property bool searchable: options.length > 14
    readonly property var filtered: {
        const b = plainText(query.text).split(" ");
        return !searchable || !query.text ? options : options.filter(o => b.every(p => plainText(o.name + " " + o.value).includes(p)));
    }
    function plainText(s) {
        return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    }
    function choose(o) {
        // Closing destroys the calling row, so save what is needed first.
        const box = root, v = o?.value;
        box.open = false;
        if (o)
            box.chosen(v);
    }

    implicitHeight: 34
    color: "transparent"
    border { width: 1; color: open ? Theme.focusLine : Theme.track }
    onVisibleChanged: open = false
    Connections {
        target: UiState
        function onPanelChanged() {
            root.open = false;
        }
    }

    Button {
        x: 1; y: 1
        width: parent.width - 2
        height: 32
        onClicked: {
            root.open = !root.open;
            if (!root.open)
                return;
            overlay.locate();
            query.text = "";
            entries.positionViewAtIndex(root.options.findIndex(o => o.value === root.value), ListView.Center);
            if (root.searchable)
                query.forceActiveFocus();
        }
        Label { x: 11; width: parent.width - 46; height: 32; text: root.text }
        Icon { anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } name: root.open ? "above" : "below" }
    }
    Component.onDestruction: open = false

    // While open it hangs from the window root, so nothing clips or covers it.
    // It must come back when closed: destroying it after the window crashes Quickshell on reload.
    MouseArea {
        id: overlay
        parent: root.open ? root.QsWindow.contentItem : root
        anchors.fill: parent
        z: 1000
        visible: root.open
        acceptedButtons: Qt.AllButtons
        onPressed: root.open = false
        onWheel: root.open = false
        onWidthChanged: if (root.open) locate()
        onHeightChanged: if (root.open) locate()

        function locate() {
            const p = root.mapToItem(overlay, 0, 0);
            const wanted = Math.min(root.options.length, 14) * 30 + 2 + (root.searchable ? 34 : 0);
            const below = height - p.y - 38 - 8;
            const above = p.y - 4 - 8;
            const upwards = wanted > below && above > below;
            box.height = Math.min(wanted, upwards ? above : below);
            box.x = p.x;
            box.y = upwards ? p.y - 4 - box.height : p.y + 38;
        }
        Rectangle {
            id: box
            width: root.width
            color: Theme.base
            border { width: 1; color: Theme.focusLine }
            MouseArea { anchors.fill: parent } // clicks on the border or the search field do not close it
            Label { visible: root.searchable && query.text === ""; x: 12; y: 1; height: 33; text: I18n.t("search"); color: Theme.faint }
            TextInput {
                id: query
                visible: root.searchable
                x: 12; y: 1
                width: parent.width - 24
                height: 33
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.ink
                selectionColor: Theme.focusLine
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                onTextEdited: entries.currentIndex = 0
                onAccepted: root.choose(root.filtered[entries.currentIndex])
                Keys.onEscapePressed: root.open = false
                Keys.onDownPressed: entries.incrementCurrentIndex()
                Keys.onUpPressed: entries.decrementCurrentIndex()
            }
            Rectangle { visible: root.searchable; x: 1; y: 34; width: parent.width - 2; height: 1; color: Theme.line }
            ListView {
                id: entries
                anchors { fill: parent; margins: 1; topMargin: root.searchable ? 35 : 1 }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.open ? root.filtered : []
                delegate: Button {
                    id: option
                    required property var modelData
                    required property int index
                    active: root.searchable && query.text !== "" && index === entries.currentIndex
                    width: ListView.view.width
                    height: 30
                    passWheel: true
                    onClicked: root.choose(modelData)
                    Label { x: 11; width: parent.width - 46; height: 30; text: option.modelData.name; color: option.modelData.value === root.value ? Theme.ink : Theme.muted }
                    Rectangle {
                        visible: option.modelData.value === root.value
                        anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter }
                        width: 8; height: 8
                        color: Theme.highlight
                    }
                }
            }
        }
    }
}
