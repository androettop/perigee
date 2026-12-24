import QtQuick
import QtQuick.Shapes
import qs.components
import qs.services

// Draws on a screenshot before it is copied
FocusScope {
    id: root
    required property var screen
    readonly property rect area: Capture.editing.area
    readonly property var tools: [["f", "arrow"], ["b", "box"], ["p", "pen"], ["t", "text"], ["c", "cover"], ["d", "blur"]]
    readonly property var colors: [Theme.accent, "#ee3a1f", "#f2b200", "#dcd9cf", "#0a0b0a"]
    // How to blur, and the size of the averages it is made of: 0 takes the color around it instead
    readonly property var blurs: [["blur", 56], ["flat", 0], ["pixels", 20]]
    property int blurring: 0
    property string tool: "arrow"
    property color tone: colors[1]
    property var current: null // the one being drawn: { tool, color, points } or { tool, color, points, text }
    property bool finishing: false
    focus: true

    function undo() {
        if (marks.count)
            marks.remove(marks.count - 1);
    }
    function finish() {
        if (finishing)
            return;
        typing.accept();
        if (!marks.count)
            return Capture.confirm(screen, area, Capture.editing.density);
        finishing = true;
        const file = `${Capture.folder}/drawing-${Capture.number}.png`, d = Capture.editing.density;
        drawing.grabToImage(r => {
            r.saveToFile(file);
            Capture.confirm(screen, area, d, file);
        }, Qt.size(Math.round(area.width * d), Math.round(area.height * d)));
    }

    ListModel { id: marks }
    Rectangle { anchors.fill: parent; color: Theme.base }

    Rectangle {
        x: view.x - 1; y: view.y - 1
        width: view.width * view.scale + 2; height: view.height * view.scale + 2
        color: Theme.line
    }
    // At its place if the toolbar leaves room; otherwise it moves down and shrinks to fit.
    Item {
        id: view
        readonly property real room: root.height - Theme.barHeight
        scale: Math.min(1, room / root.area.height)
        transformOrigin: Item.TopLeft
        x: root.area.x + (root.area.width - root.area.width * scale) / 2
        y: Theme.barHeight + Math.max(0, Math.min(root.area.y - Theme.barHeight, room - root.area.height * scale))
        width: root.area.width
        height: root.area.height
        clip: true

        Image {
            id: shot
            x: -root.area.x
            y: -root.area.y
            width: root.width
            height: root.height
            source: "file://" + Capture.frozen(root.screen.name)
            cache: false
        }
        Item {
            id: drawing
            anchors.fill: parent
            Repeater {
                model: marks
                Mark {
                    required property string mark
                    data_: JSON.parse(mark)
                }
            }
        }
        Mark { data_: root.current }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
            onPressed: e => {
                if (e.button === Qt.RightButton)
                    return root.undo();
                typing.accept();
                if (root.tool === "text")
                    typing.begin(e.x, e.y);
                else
                    root.current = { tool: root.tool, color: root.tone.toString(), seed: Math.random(), style: root.blurring, points: [Qt.point(e.x, e.y)] };
            }
            onPositionChanged: e => {
                if (!root.current)
                    return;
                const c = root.current, p = Qt.point(Math.max(0, Math.min(width, e.x)), Math.max(0, Math.min(height, e.y)));
                root.current = { tool: c.tool, color: c.color, seed: c.seed, style: c.style, points: c.tool === "pen" ? [...c.points, p] : [c.points[0], p] };
            }
            onReleased: {
                const c = root.current;
                root.current = null;
                if (c && c.points.length > 1)
                    root.add(c);
            }
        }
        TextInput {
            id: typing
            visible: false
            color: root.tone
            font { family: Theme.font; pixelSize: 20; bold: true }
            cursorDelegate: Rectangle { width: 2; color: root.tone }
            function begin(px, py) {
                x = px;
                y = py - height / 2;
                visible = true;
                forceActiveFocus();
            }
            function accept() {
                if (visible && text.trim())
                    root.add({ tool: "text", color: root.tone.toString(), points: [Qt.point(x, y)], text });
                dismiss();
            }
            function dismiss() {
                text = "";
                visible = false;
                keys.forceActiveFocus();
            }
            onAccepted: accept()
            Keys.onEscapePressed: dismiss()
        }
    }
    function add(m) {
        marks.append({ mark: JSON.stringify({ tool: m.tool, color: m.color, text: m.text ?? "", seed: m.seed ?? 0, style: m.style ?? 0, points: m.points.map(p => ({ x: p.x, y: p.y })) }) });
    }

    component Mark: Item {
        id: item
        property var data_
        readonly property var points: data_?.points ?? []
        readonly property var a: points[0] ?? { x: 0, y: 0 }
        readonly property var b: points[points.length - 1] ?? a
        readonly property string kind: points.length > 1 || data_?.text ? data_.tool : ""
        anchors.fill: parent

        Rectangle {
            visible: item.kind === "box" || item.kind === "cover"
            x: Math.min(item.a.x, item.b.x)
            y: Math.min(item.a.y, item.b.y)
            width: Math.abs(item.a.x - item.b.x)
            height: Math.abs(item.a.y - item.b.y)
            color: item.kind === "cover" ? item.data_.color : "transparent"
            border { width: item.kind === "box" ? 3 : 0; color: item.data_?.color ?? "transparent" }
        }
        // Whole pixels, so that no edge is left half covered
        Item {
            id: blurred
            readonly property var style: root.blurs[item.data_?.style ?? 0]
            readonly property size cells: style[1] ? Qt.size(Math.max(1, Math.round(width / style[1])), Math.max(1, Math.round(height / style[1]))) : Qt.size(1, 1)
            visible: item.kind === "blur"
            x: Math.floor(Math.min(item.a.x, item.b.x))
            y: Math.floor(Math.min(item.a.y, item.b.y))
            width: Math.ceil(Math.max(item.a.x, item.b.x)) - x
            height: Math.ceil(Math.max(item.a.y, item.b.y)) - y
            ShaderEffect {
                id: around
                width: 1
                height: 1
                visible: false
                blending: false
                readonly property var source: shot
                readonly property size screen: Qt.size(root.width, root.height)
                readonly property vector4d area: Qt.vector4d(root.area.x, root.area.y, root.area.x + root.area.width, root.area.y + root.area.height)
                readonly property vector4d hidden: Qt.vector4d(root.area.x + blurred.x, root.area.y + blurred.y, root.area.x + blurred.x + blurred.width, root.area.y + blurred.y + blurred.height)
                fragmentShader: Qt.resolvedUrl("../shaders/around.frag.qsb")
            }
            ShaderEffect {
                id: averages
                width: blurred.cells.width
                height: blurred.cells.height
                visible: false
                blending: false
                readonly property var source: shot
                readonly property real seed: item.data_?.seed ?? 0
                readonly property size cells: blurred.cells
                readonly property vector4d hidden: Qt.vector4d((root.area.x + blurred.x) / root.width, (root.area.y + blurred.y) / root.height, blurred.width / root.width, blurred.height / root.height)
                fragmentShader: Qt.resolvedUrl("../shaders/average.frag.qsb")
            }
            ShaderEffect {
                anchors.fill: parent
                blending: false
                readonly property var source: ShaderEffectSource { sourceItem: blurred.style[1] ? averages : around; textureSize: blurred.cells; smooth: false }
                readonly property size cells: blurred.cells
                readonly property real squares: blurred.style[0] === "pixels" ? 1 : 0
                fragmentShader: Qt.resolvedUrl("../shaders/smooth.frag.qsb")
            }
        }
        Shape {
            visible: item.kind === "arrow" || item.kind === "pen"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: item.data_?.color ?? "transparent"
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: {
                        if (item.kind === "pen")
                            return item.points.map(p => Qt.point(p.x, p.y));
                        if (item.kind !== "arrow")
                            return [];
                        const { a, b } = item, angle = Math.atan2(b.y - a.y, b.x - a.x), size = Math.min(18, Math.hypot(b.x - a.x, b.y - a.y) / 2);
                        const side = s => Qt.point(b.x - size * Math.cos(angle + s * 0.5), b.y - size * Math.sin(angle + s * 0.5));
                        const tip = Qt.point(b.x, b.y);
                        return [Qt.point(a.x, a.y), tip, side(1), tip, side(-1)];
                    }
                }
            }
        }
        Text {
            visible: item.kind === "text"
            x: item.a.x
            y: item.a.y
            text: item.data_?.text ?? ""
            textFormat: Text.PlainText
            color: item.data_?.color ?? "transparent"
            font { family: Theme.font; pixelSize: 20; bold: true }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            e.accepted = true;
            const tool = root.tools.find(t => t[0] === e.text.toLowerCase());
            if (e.key === Qt.Key_Escape)
                Capture.cancel();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
                root.finish();
            else if (e.key === Qt.Key_Backspace || e.key === Qt.Key_Z && e.modifiers & Qt.ControlModifier)
                root.undo();
            else if (root.tool === "blur" && e.key >= Qt.Key_1 && e.key < Qt.Key_1 + root.blurs.length)
                root.blurring = e.key - Qt.Key_1;
            else if (root.tool !== "blur" && e.key >= Qt.Key_1 && e.key < Qt.Key_1 + root.colors.length)
                root.tone = root.colors[e.key - Qt.Key_1];
            else if (tool)
                root.tool = tool[1];
        }
    }

    Rectangle {
        width: parent.width
        height: Theme.barHeight
        color: Theme.base
        MouseArea { anchors.fill: parent }
        Row {
            x: 14
            height: parent.height
            Label { height: parent.height; text: ":"; color: Theme.highlight; font.bold: true }
            Label { height: parent.height; text: "s"; color: Theme.muted; rightPadding: 16 }
            Repeater {
                model: root.tools
                Rectangle {
                    id: option
                    required property var modelData
                    readonly property bool selected: root.tool === modelData[1]
                    anchors.verticalCenter: parent.verticalCenter
                    width: name.implicitWidth + 16
                    height: 22
                    color: selected ? Theme.highlight : "transparent"
                    Row {
                        id: name
                        anchors.centerIn: parent
                        spacing: 6
                        Label { text: option.modelData[0]; color: option.selected ? Theme.base : Theme.faint }
                        Label { text: I18n.t(option.modelData[1]); color: option.selected ? Theme.base : Theme.ink }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.tool = option.modelData[1] }
                }
            }
            Item { width: 20; height: 1 }
            Repeater {
                model: root.tool === "blur" ? root.blurs : []
                Rectangle {
                    id: way
                    required property var modelData
                    required property int index
                    readonly property bool selected: root.blurring === index
                    anchors.verticalCenter: parent.verticalCenter
                    width: wayName.implicitWidth + 16
                    height: 22
                    color: "transparent"
                    border { width: 1; color: selected ? Theme.highlight : "transparent" }
                    Row {
                        id: wayName
                        anchors.centerIn: parent
                        spacing: 6
                        Label { text: way.index + 1; color: Theme.faint }
                        Label { text: I18n.t(way.modelData[0] === "blur" ? "soft" : way.modelData[0]); color: way.selected ? Theme.ink : Theme.muted }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.blurring = way.index }
                }
            }
            Repeater {
                model: root.tool === "blur" ? [] : root.colors
                Item {
                    id: swatch
                    required property color modelData
                    width: 26
                    height: parent.height
                    Rectangle {
                        anchors.centerIn: parent
                        width: 20; height: 20
                        color: "transparent"
                        border { width: 1; color: Qt.colorEqual(root.tone, swatch.modelData) ? Theme.ink : "transparent" }
                        Rectangle { anchors.centerIn: parent; width: 14; height: 14; color: swatch.modelData; border { width: 1; color: Theme.line } }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.tone = swatch.modelData }
                }
            }
        }
        KeyHints {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            keys: [["ctrl+z", "undo"], ["enter", "done"], ["esc", "cancel"]]
        }
    }
}
