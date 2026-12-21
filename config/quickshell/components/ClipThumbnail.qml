import QtQuick
import Quickshell
import Quickshell.Io

Image {
    id: root
    property string clipId: ""
    readonly property string file: Quickshell.env("XDG_RUNTIME_DIR") + "/perigee/clip-" + clipId
    width: 64
    height: 36
    sourceSize.width: 128
    asynchronous: true
    fillMode: Image.PreserveAspectCrop

    Process {
        running: root.clipId !== ""
        command: ["sh", "-c", 'mkdir -p "${2%/*}"; [ -s "$2" ] || cliphist decode "$1" > "$2"', "_", root.clipId, root.file]
        onExited: root.source = "file://" + root.file
    }
}
