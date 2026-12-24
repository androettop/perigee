import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.ui.settings

FloatingWindow {
    id: root
    readonly property var groups: [
        [["theme", appearancePage], ["wallpaper", wallpaperPage], ["windows", windowsPage], ["bar", barPage]],
        [["display and sleep", displayPage], ["sound", soundPage], ["notifications", notificationsPage], ["keyboard and mouse", inputPage], ["language", languagePage], ["screenshot", capturePage]],
        [["clock and weather", clockPage]],
        Extras.settings.map(e => [e.name, e.settings, e.title, e.icon])
    ].filter(g => g.length)
    readonly property var icons: ({
        "theme": "brush", "wallpaper": "picture", "windows": "window", "bar": "bar", "display and sleep": "screen", "sound": "speaker", "notifications": "bell",
        "keyboard and mouse": "keyboard", "language": "globe", "screenshot": "crop", "clock and weather": "clock"
    })
    readonly property var sections: groups.reduce((l, g) => l.concat(g), [])
    readonly property int current: Math.max(0, sections.findIndex(s => s[0] === UiState.settingsSection))

    title: I18n.t("settings")
    implicitWidth: 880
    implicitHeight: 620
    color: Theme.base
    onVisibleChanged: if (!visible) UiState.settingsOpen = false
    Component.onCompleted: Displays.load()

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const d = e.key === Qt.Key_Down ? 1 : e.key === Qt.Key_Up ? -1 : 0;
            if (e.key === Qt.Key_Escape)
                page.item?.browsing ? page.item.browsing = false : UiState.settingsOpen = false;
            else if (d)
                UiState.settingsSection = root.sections[(root.current + d + root.sections.length) % root.sections.length][0];
        }

        Flickable {
            width: 220
            height: parent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: index.height + 24
            Column {
                id: index
                y: 8
                Repeater {
                    model: root.groups
                    Column {
                        id: group
                        required property var modelData
                        required property int index
                        Item {
                            visible: group.index > 0
                            width: 220
                            height: 17
                            Divider { y: 8 }
                        }
                        Repeater {
                            model: group.modelData
                            Button {
                                id: tab
                                required property var modelData
                                width: 220
                                height: 34
                                active: modelData[0] === root.sections[root.current][0]
                                onClicked: UiState.settingsSection = modelData[0]
                                Rectangle { visible: tab.active; width: 2; height: parent.height; color: Theme.highlight }
                                Icon { x: 18; y: 9; name: tab.modelData[3] ?? root.icons[tab.modelData[0]] ?? ""; color: tab.active ? Theme.highlight : Theme.muted }
                                Label { x: 46; height: 34; width: 166; text: tab.modelData[2] ?? I18n.t(tab.modelData[0]); color: tab.active ? Theme.ink : Theme.muted }
                            }
                        }
                    }
                }
            }
        }
        Rectangle { x: 220; width: 1; height: parent.height; color: Theme.line }

        Flickable {
            id: view
            anchors { fill: parent; leftMargin: 221 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: page.height + 48
            Loader {
                id: page
                x: 28; y: 24
                width: Math.min(760, view.width - 56)
                sourceComponent: root.sections[root.current][1]
                onSourceComponentChanged: view.contentY = 0
            }
        }
    }

    Component { id: appearancePage; AppearancePage {} }
    Component { id: wallpaperPage; WallpaperPage {} }
    Component { id: windowsPage; WindowsPage {} }
    Component { id: barPage; BarPage {} }
    Component { id: displayPage; DisplayPage {} }
    Component { id: soundPage; SoundPage {} }
    Component { id: notificationsPage; NotificationsPage {} }
    Component { id: inputPage; InputPage {} }
    Component { id: languagePage; LanguagePage {} }
    Component { id: capturePage; CapturePage {} }
    Component { id: clockPage; ClockPage {} }
}
