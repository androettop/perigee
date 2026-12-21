import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root
    anchors { top: true; left: true; right: true }
    exclusiveZone: 0
    readonly property int contentHeight: 192
    implicitHeight: 18 + 34 + contentHeight + 19
    color: Theme.base
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "perigee-theme"

    contentItem.transform: SlideIn { shown: root.visible; dy: -10 }
    component Heading: Label {
        property int section
        height: 24
        color: ThemeKeys.section === section ? Theme.ink : Theme.faint
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 18; bottomMargin: 19 }
        spacing: 48

        Column {
            Layout.preferredWidth: 360
            Layout.alignment: Qt.AlignTop
            spacing: 10
            Heading { text: I18n.t("accent"); section: 0 }
            AccentPicker {}
        }

        Column {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 10
            Heading { text: I18n.t("wallpaper"); section: 1 }
            WallpaperPicker { width: parent.width; height: root.contentHeight; onBrowse: UiState.openSettings("wallpaper") }
        }

        Column {
            Layout.preferredWidth: 400
            Layout.alignment: Qt.AlignTop
            Heading { text: I18n.t("windows"); section: 2 }
            Item { width: 1; height: 10 }
            Repeater {
                model: ThemeKeys.sliders
                Item {
                    id: slider
                    required property var modelData
                    required property int index
                    width: 400
                    height: root.contentHeight / 4
                    Label {
                        height: parent.height
                        text: I18n.t(slider.modelData.name)
                        color: ThemeKeys.section === 2 && ThemeKeys.row === slider.index ? Theme.highlight : Theme.muted
                    }
                    Slider {
                        x: 116
                        anchors.verticalCenter: parent.verticalCenter
                        width: 200
                        handle: false
                        min: slider.modelData.min
                        max: slider.modelData.max
                        value: Theme[slider.modelData.key]
                        onMoved: v => ThemeKeys.adjust(slider.modelData, v)
                    }
                    Label { x: 332; height: parent.height; text: slider.modelData.format(Theme[slider.modelData.key]) }
                }
            }
        }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.focusLine }
}
