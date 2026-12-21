import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

Row {
    id: root
    property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property int active: monitor?.activeWorkspace?.id ?? -1
    readonly property var used: Hyprland.workspaces.values.map(w => w.id).filter(i => i > 0)
    readonly property int count: Math.max(Settings.workspaces, active, ...used)

    function go(n) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${n} })`);
    }

    Repeater {
        model: root.count
        Rectangle {
            id: workspace
            required property int index
            readonly property int n: index + 1
            readonly property bool current: n === root.active
            visible: n <= Settings.workspaces || current || root.used.includes(n)
            width: number.width + 16
            height: 22
            color: !current ? "transparent" : root.monitor?.focused ? Theme.highlight : Theme.selection
            Label {
                id: number
                anchors.centerIn: parent
                text: workspace.n
                font.bold: workspace.current
                color: workspace.current && root.monitor?.focused ? Theme.base
                    : workspace.current || root.used.includes(workspace.n) || area.containsMouse ? Theme.ink : Theme.faint
            }
            MouseArea {
                id: area
                anchors { fill: parent; topMargin: -5; bottomMargin: -5 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go(workspace.n)
                onWheel: e => root.go(e.angleDelta.y > 0 ? '"e-1"' : '"e+1"')
            }
        }
    }
}
