import QtQuick
import qs.services

// The Claude Code mascot, as drawn in the terminal: each dot is 1x2.
Item {
    id: root
    property color color: Claude.color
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
    width: 18
    height: 10
    Repeater {
        model: root.segments
        Rectangle {
            required property var modelData
            x: modelData[0]; y: modelData[1] * 2
            width: modelData[2]; height: 2
            color: root.color
        }
    }
}
