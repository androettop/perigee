import QtQuick
import qs.services

Item {
    id: root
    property string icon
    property string app: ""
    property int value
    property bool off: false
    property bool clickable: true
    signal moved(real v)
    signal tapped

    width: parent.width
    height: 34
    Button {
        x: -8; y: 1; width: 32; height: 32
        enabled: root.clickable
        onClicked: root.tapped()
        AppIcon { visible: root.app !== ""; anchors.centerIn: parent; app: root.app; colored: true; opacity: root.off ? 0.4 : 1 }
        Icon { visible: root.app === ""; anchors.centerIn: parent; name: root.icon; color: root.off ? Theme.faint : Theme.ink }
    }
    Label { visible: root.app !== ""; x: 32; width: 100; height: 34; text: root.app; color: root.off ? Theme.faint : Theme.muted }
    Slider {
        x: root.app ? 144 : 32
        width: parent.width - x - 56
        anchors.verticalCenter: parent.verticalCenter
        value: root.value
        off: root.off
        onMoved: v => root.moved(v)
    }
    Label { anchors.right: parent.right; height: 34; text: root.off ? I18n.t("muted") : root.value; color: root.off ? Theme.faint : Theme.ink }
}
