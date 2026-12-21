import QtQuick
import qs.services

// Striped flags; the rest are shown as letters.
Item {
    id: root
    property string country
    readonly property var glyphs: ({
        ar: { direction: "h", stripes: ["#7fb2d6", "#dcd9cf", "#7fb2d6"] },
        it: { direction: "v", stripes: ["#4f9a68", "#dcd9cf", "#c8473f"] },
        es: { direction: "h", stripes: ["#c8473f", "#d6a63a", "#c8473f"] },
        fr: { direction: "v", stripes: ["#4a6fb0", "#dcd9cf", "#c8473f"] },
        de: { direction: "h", stripes: ["#33342f", "#c8473f", "#d6a63a"] },
        mx: { direction: "v", stripes: ["#3f7f58", "#dcd9cf", "#c8473f"] },
        co: { direction: "h", stripes: ["#d6a63a", "#4a6fb0", "#c8473f"] },
        pe: { direction: "v", stripes: ["#c8473f", "#dcd9cf", "#c8473f"] }
    })
    readonly property var glyph: glyphs[country] ?? null
    visible: country !== ""
    implicitWidth: glyph ? 18 : letters.implicitWidth
    implicitHeight: 12

    Repeater {
        model: root.glyph?.stripes ?? []
        Rectangle {
            required property int index
            required property string modelData
            readonly property bool h: root.glyph?.direction === "h"
            x: h ? 0 : index * 6
            y: h ? index * 4 : 0
            width: h ? 18 : 6
            height: h ? 4 : 12
            color: modelData
        }
    }
    Rectangle { visible: root.country === "ar"; x: 8; y: 5; width: 2; height: 2; color: "#d6a63a" }
    Label { id: letters; visible: !root.glyph; anchors.verticalCenter: parent.verticalCenter; text: root.glyph ? "" : root.country; color: Theme.faint }
}
