import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

// Dithering is drawn live while it is being adjusted. Once settled it is baked to ~/.cache and the shader is unloaded.
PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.shown === "plain" ? Theme.plainColor : "black"
    Behavior on color { ColorAnimation { duration: 1200 } }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "perigee-wallpaper"

    readonly property int pixelWidth: Math.round(width * devicePixelRatio)
    readonly property int pixelHeight: Math.round(height * devicePixelRatio)
    readonly property bool dithered: Theme.shown !== "plain" && Theme.adjustment.dither !== "no"
    readonly property string file: dithered && pixelWidth > 0 ? Wallpapers.bakedPath(Theme.adjustment, pixelWidth, pixelHeight, Theme.adjustment.color === "accent" ? Theme.accent : "") : ""
    property string baked: ""
    readonly property bool settled: dithered && baked === file

    onFileChanged: lookup.restart()
    Timer {
        id: lookup
        interval: 30
        onTriggered: if (root.file) exists.exec(["test", "-s", root.file])
    }
    Process {
        id: exists
        onExited: code => {
            if (code === 0 && command[2] === root.file)
                root.baked = root.file;
            else {
                workshop.fades = root.switching;
                root.switching = false;
                bake.restart();
            }
        }
    }
    Timer {
        id: bake
        interval: 1300 // after the fade
        onTriggered: {
            const f = root.file, live = workshop.item;
            if (!f || root.settled)
                return;
            if (!live?.ready)
                return restart();
            live.grabToImage(r => {
                // Keeps the 12 most recent.
                Quickshell.execDetached(["sh", "-c", 'cd "$1" && ls -t | tail -n +13 | xargs -r rm --', "_", Wallpapers.bakedDir]);
                if (r.saveToFile(f) && f === root.file)
                    root.baked = f;
            }, Qt.size(root.pixelWidth, root.pixelHeight));
        }
    }

    // Each picture fades in over whatever is showing, even halfway through another fade. Once in, the ones below go.
    readonly property string picture: pixelWidth <= 0 ? "" : settled ? "file://" + file : dithered ? "" : Wallpapers.path(Theme.shown, pixelWidth)
    readonly property real strength: dithered ? 1 : Theme.adjustment.opacity
    property string showing: ""
    // Another wallpaper was picked and it is not known yet whether it is baked: the one before stays meanwhile.
    property bool switching: false
    Connections { target: Theme; function onShownChanged() { root.switching = true; } }
    onPictureChanged: change()
    Component.onCompleted: change()
    function change() {
        const below = [...stack.children];
        if (picture)
            layer.createObject(stack, { source: picture, instant: workshop.active });
        else if (dithered)
            return; // drawn live on top
        for (const l of below) {
            l.strength = l.strength; // no longer follows the slider
            if (!picture || strength < 1)
                l.leave();
        }
    }
    Item { id: stack; anchors.fill: parent }
    Component {
        id: layer
        Image {
            id: self
            property bool instant
            property bool entered: false
            property real strength: root.strength
            property real presence: 0
            opacity: presence * strength
            anchors.fill: parent
            asynchronous: true
            sourceSize: Qt.size(root.pixelWidth, root.pixelHeight)
            fillMode: Image.PreserveAspectCrop

            function enter() {
                if (entered || status !== Image.Ready)
                    return;
                entered = true;
                root.showing = source;
                root.switching = false;
                fade.duration = instant ? 0 : 1200;
                fade.to = 1;
                fade.start();
            }
            function leave() {
                entered = true;
                fade.stop();
                fade.duration = 1200;
                fade.to = 0;
                fade.start();
            }
            onStatusChanged: enter()
            Component.onCompleted: enter() // already in memory
            NumberAnimation {
                id: fade
                target: self
                property: "presence"
                easing.type: Easing.InOutQuad
                onFinished: {
                    if (to === 0)
                        return self.destroy();
                    const all = [...stack.children];
                    all.slice(0, all.indexOf(self)).forEach(l => l.destroy());
                }
            }
        }
    }
    Loader {
        id: workshop
        property bool fades // for another wallpaper, not for an adjustment
        onLoaded: {
            appear.duration = fades ? 1200 : 0;
            appear.restart();
            fades = false;
        }
        NumberAnimation on opacity { id: appear; running: false; from: 0; to: 1; easing.type: Easing.InOutQuad }
        active: root.dithered && !root.switching && root.showing !== "file://" + root.file
        width: root.pixelWidth
        height: root.pixelHeight
        scale: 1 / root.devicePixelRatio
        transformOrigin: Item.TopLeft
        sourceComponent: DitheredImage {
            image: Wallpapers.path(Theme.shown, root.pixelWidth)
            adjustment: Theme.adjustment
        }
    }
}
