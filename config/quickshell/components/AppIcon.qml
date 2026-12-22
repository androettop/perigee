import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// The tray always shows the original: apps change it to show their state.
Item {
    id: root
    property string app
    property string image: DesktopEntries.applications.values.length ? Quickshell.iconPath(DesktopEntries.heuristicLookup(app)?.icon ?? "", true) : ""
    property string fallback: "note"
    property bool colored: false
    property bool original: false
    property color color: colored && drawn in marks ? marks[drawn] : Theme.muted
    readonly property var marks: ({ discord: "#7983f5", steam: "#66c0f4", spotify: "#1ed760" })
    readonly property string key: app.toLowerCase()
    readonly property string drawn: original && image ? "" : ["discord", "steam", "obs", "spotify"].find(n => key.includes(n))
        ?? (key.includes("vesktop") ? "discord" : image ? "" : fallback)
    width: 16
    height: 16

    Icon { visible: root.drawn !== ""; name: root.drawn; color: root.color }
    Image {
        visible: root.drawn === ""
        anchors.fill: parent
        sourceSize: Qt.size(32, 32)
        source: root.drawn === "" ? root.image : ""
        layer.enabled: !root.colored
        layer.effect: MultiEffect { saturation: -1 }
    }
}
