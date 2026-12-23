import QtQuick
import qs.services

// The Claude Code mascot, as drawn in the terminal: each dot is twice as tall as wide.
Item {
    id: root
    property color color: Claude.color
    property int dot: 1
    readonly property var segments: { // [x, y, width]
        const t = [];
        ["...############...", "...#.########.#...", ".################.", "...############...", "....#.#....#.#...."]
            .forEach((row, y) => {
                const strip = /#+/g;
                for (let m; m = strip.exec(row);)
                    t.push([m.index, y, m[0].length]);
            });
        return t;
    }
    width: 18 * dot
    height: 10 * dot
    Repeater {
        model: root.segments
        Rectangle {
            required property var modelData
            x: modelData[0] * root.dot; y: modelData[1] * 2 * root.dot
            width: modelData[2] * root.dot; height: 2 * root.dot
            color: root.color
        }
    }
}
