import QtQuick
import qs.components
import qs.services

// A small view of a wallpaper: the gallery as a mosaic of its pictures, plain as its color, "" as a folder.
Rectangle {
    id: root
    property string which
    color: which === "plain" ? Theme.plainColor : Theme.base
    clip: true

    component Picture: Image {
        asynchronous: true
        sourceSize.width: 360
        fillMode: Image.PreserveAspectCrop
    }
    Picture { visible: root.which !== "gallery"; anchors.fill: parent; source: root.which && root.which !== "gallery" ? Wallpapers.path(root.which, 0) : "" }
    Grid {
        visible: root.which === "gallery"
        anchors.fill: parent
        columns: 2
        spacing: 1
        Repeater {
            model: Theme.gallery.slice(0, 4)
            Picture {
                required property string modelData
                width: (root.width - 1) / 2
                height: (root.height - 1) / 2
                source: Wallpapers.path(modelData, 0)
            }
        }
    }
    Icon { visible: !root.which; anchors.centerIn: parent; name: "folder" }
}
