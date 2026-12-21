import QtQuick
import qs.components
import qs.services

ListView {
    id: strip
    property real tileWidth: Math.min(400, (width - 24) / 4)
    signal browse

    height: 148
    orientation: ListView.Horizontal
    spacing: 8
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: [...Wallpapers.entries, ""]
    currentIndex: Wallpapers.entries.indexOf(Theme.wallpaper)
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    // Either wheel scrolls sideways. On top, as the buttons would take the wheel, but clicks go through.
    MouseArea {
        z: 1
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: e => {
            const d = e.angleDelta.x || e.angleDelta.y;
            strip.contentX = Math.max(strip.originX, Math.min(strip.originX + strip.contentWidth - strip.width, strip.contentX - d));
        }
    }
    delegate: Button {
        id: wallpaper
        required property string modelData
        width: strip.tileWidth
        height: strip.height
        border { width: 1; color: Theme.wallpaper === modelData ? Theme.highlight : Theme.line }
        onClicked: modelData ? Theme.wallpaper = modelData : strip.browse()
        WallpaperThumb {
            x: 9; y: 9
            width: parent.width - 18
            height: parent.height - 44
            which: wallpaper.modelData
        }
        Label { x: 9; y: parent.height - 35; width: parent.width - (remove.visible ? 40 : 18); height: 34; text: wallpaper.modelData ? Wallpapers.name(wallpaper.modelData) : I18n.t("choose a file") }
        Button {
            id: remove
            visible: Theme.customWallpapers.includes(wallpaper.modelData)
            x: parent.width - 32; y: parent.height - 33; width: 30; height: 30
            onClicked: Wallpapers.remove(wallpaper.modelData)
            Icon { anchors.centerIn: parent; name: "cross" }
        }
    }
}
