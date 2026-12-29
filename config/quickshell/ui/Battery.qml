import QtQuick
import QtQuick.Shapes
import qs.components
import qs.services

// The charge fills the battery, dim enough to read the number on it. Plugged in, a bolt takes the place of the tip.
Item {
    id: root
    readonly property bool low: SystemUsage.battery <= 15 && !SystemUsage.charging
    readonly property color tone: low ? Theme.highlight : Theme.ink
    readonly property color edge: low ? Theme.highlight : Theme.muted
    implicitWidth: 41 // the same with the bolt
    implicitHeight: 16

    Rectangle {
        width: 32
        height: 16
        color: "transparent"
        border { width: 1; color: root.edge }
        Rectangle {
            x: 2; y: 2
            width: Math.max(1, Math.round(28 * SystemUsage.battery / 100))
            height: 12
            color: Qt.alpha(root.tone, 0.3)
        }
        Text {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: SystemUsage.battery
            color: root.tone
            font { family: Theme.font; pixelSize: 11; bold: true }
        }
    }
    Shape {
        visible: SystemUsage.charging
        x: 34; y: 2
        width: 7
        height: 12
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: root.tone; PathSvg { path: "M4.600 0L0 6.800h2.900L2.300 12 7 5H4z" } }
    }
    Rectangle { visible: !SystemUsage.charging; x: 32; y: 5; width: 3; height: 6; color: root.edge }
}
