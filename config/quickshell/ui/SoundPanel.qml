import QtQuick
import qs.components
import qs.services

Column {
    id: root
    property int margin: 18
    readonly property int contentWidth: width - margin * 2
    spacing: 14

    component VolumeRow: LevelRow {
        property var node
        value: Math.round((node?.audio?.volume ?? 0) * 100)
        off: node?.audio?.muted ?? true
        onMoved: v => Audio.set(node, v)
        onTapped: Audio.toggleMute(node)
    }
    component DeviceRow: Column {
        id: device
        property string name
        property var node
        property var nodes
        property string icon
        property string muted
        signal chosen(var node)
        x: root.margin
        width: root.contentWidth
        spacing: 4
        Item {
            width: parent.width
            height: 34
            Label { height: 34; text: device.name; color: Theme.muted }
            Dropdown {
                x: 82
                width: parent.width - x
                text: Audio.name(device.node)
                value: device.node
                options: device.nodes.map(n => ({ name: Audio.name(n), value: n }))
                onChosen: n => device.chosen(n)
            }
        }
        VolumeRow { node: device.node; icon: off ? device.muted : device.icon }
    }

    DeviceRow { name: I18n.t("output"); icon: "speaker"; muted: "muted"; node: Audio.output; nodes: Audio.outputs; onChosen: n => Audio.chooseOutput(n) }
    DeviceRow { name: I18n.t("input"); node: Audio.input; nodes: Audio.inputs; icon: "microphone"; muted: "silent"; onChosen: n => Audio.chooseInput(n) }

    Column {
        visible: Audio.apps.length > 0
        x: root.margin
        width: root.contentWidth
        Button {
            x: -8
            width: parent.width + 8
            height: 34
            onClicked: Settings.mixerOpen = !Settings.mixerOpen
            Label { id: title; x: 8; height: 34; text: I18n.t("applications"); color: Theme.muted }
            Label { anchors { left: title.right; leftMargin: 10 } height: 34; text: Audio.apps.length; color: Theme.faint }
            Icon { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: Settings.mixerOpen ? "above" : "below" }
        }
        Repeater {
            // By count and not by content, so rows survive while being dragged.
            model: Settings.mixerOpen ? Audio.apps.length : 0
            LevelRow {
                required property int index
                readonly property var item: Audio.apps[index]
                readonly property var node: item?.nodes[0]
                app: item?.name ?? ""
                value: Math.round((node?.audio?.volume ?? 0) * 100)
                off: node?.audio?.muted ?? true
                onMoved: v => item.nodes.forEach(n => Audio.set(n, v))
                onTapped: {
                    const m = !node.audio.muted;
                    item.nodes.forEach(n => n.audio.muted = m);
                }
            }
        }
    }
}
