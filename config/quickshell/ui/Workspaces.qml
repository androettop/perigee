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
    // The fixed ones, then any other in use: some windows open in one with a huge number.
    readonly property var numbers: {
        const fixed = Array.from({ length: Settings.workspaces }, (_, i) => i + 1);
        return [...new Set([...fixed, ...used, ...(active > 0 ? [active] : [])])].sort((a, b) => a - b);
    }

    function go(n) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${n} })`);
    }

    Repeater {
        model: ScriptModel { values: root.numbers }
        Rectangle {
            id: workspace
            required property int modelData
            readonly property int n: modelData
            readonly property bool current: n === root.active
            width: number.width + 16
            height: 22
            color: !current ? "transparent" : root.monitor?.focused ? Theme.highlight : Theme.selection
            Label {
                id: number
                anchors.centerIn: parent
                text: workspace.n > 99 ? "+" : workspace.n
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
