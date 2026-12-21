import QtQuick
import qs.services

Item {
    id: root
    property url image
    property var adjustment
    property real dotSize: adjustment.dotSize
    readonly property bool ready: origin.status === Image.Ready || origin.status === Image.Null || image.toString() === ""
    readonly property color ink: adjustment.color === "accent" ? Theme.accent : adjustment.color === "light" ? Theme.ink : adjustment.color

    Rectangle { anchors.fill: parent; color: "black" }
    Image {
        id: origin
        anchors.fill: parent
        asynchronous: true
        source: root.image
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectCrop
        opacity: root.adjustment.dither === "no" ? root.adjustment.opacity : 1
        layer.enabled: root.adjustment.dither !== "no"
        layer.effect: ShaderEffect {
            readonly property real dotSize: root.dotSize
            readonly property real contrast: root.adjustment.contrast
            readonly property real levels: root.adjustment.shades
            readonly property real mode: root.adjustment.dither === "color" ? 1 : 2
            readonly property real dots: root.adjustment.style === "dots" ? 1 : 0
            readonly property real strength: root.adjustment.opacity
            readonly property size size: Qt.size(root.width, root.height)
            readonly property color color: root.ink
            readonly property color base: Theme.base
            fragmentShader: Qt.resolvedUrl("../shaders/dither.frag.qsb")
        }
    }
}
