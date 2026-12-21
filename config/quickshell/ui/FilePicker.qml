import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.components
import qs.services

Item {
    id: root
    property string folder: Quickshell.env("HOME")
    signal chosen(string file)
    signal cancelled
    property bool sounds: false

    function url(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    FolderListModel {
        id: files
        folder: root.url(root.folder)
        nameFilters: root.sounds ? ["*.wav", "*.ogg", "*.oga", "*.mp3", "*.flac"] : ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        caseSensitive: false
        showDirsFirst: true
    }
    Button {
        id: up
        width: 34; height: 34
        border { width: 1; color: Theme.line }
        enabled: root.folder !== "/"
        onClicked: root.folder = root.folder.replace(/\/[^/]+$/, "") || "/"
        Icon { anchors.centerIn: parent; name: "left" }
    }
    Label {
        anchors { left: up.right; leftMargin: 12; right: close.left; rightMargin: 12 }
        height: 34
        elide: Text.ElideLeft
        text: root.folder.replace(Quickshell.env("HOME"), "~")
    }
    Button {
        id: close
        anchors.right: parent.right
        width: 34; height: 34
        onClicked: root.cancelled()
        Icon { anchors.centerIn: parent; name: "cross" }
    }
    GridView {
        id: grid
        anchors { fill: parent; topMargin: 44 }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: Math.floor(width / 4)
        cellHeight: 118
        model: files
        delegate: Item {
            id: cell
            required property string filePath
            required property string fileName
            required property bool fileIsDir
            width: grid.cellWidth
            height: grid.cellHeight
            Button {
                anchors { fill: parent; rightMargin: 8; bottomMargin: 8 }
                border { width: 1; color: Theme.line }
                onClicked: cell.fileIsDir ? root.folder = cell.filePath : root.chosen(cell.filePath)
                Image {
                    x: 5; y: 5
                    width: parent.width - 10
                    height: 70
                    asynchronous: true
                    sourceSize.width: 260
                    fillMode: Image.PreserveAspectCrop
                    source: cell.fileIsDir || root.sounds ? "" : root.url(cell.filePath)
                }
                Icon { visible: cell.fileIsDir || root.sounds; x: (parent.width - 16) / 2; y: 32; name: cell.fileIsDir ? "folder" : "note" }
                Label { x: 9; y: 78; width: parent.width - 18; height: 28; text: cell.fileName; color: Theme.muted }
            }
        }
    }
    Label { visible: files.count === 0 && files.status === FolderListModel.Ready; y: 44; height: 34; text: I18n.t(root.sounds ? "no sounds here" : "no images here"); color: Theme.muted }
}
