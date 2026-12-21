import QtQuick
import qs.components
import qs.services
import qs.ui

SettingsPage {
    id: root
    readonly property var adjustment: Theme.adjustment
    readonly property string choice: Theme.wallpaper
    readonly property int columns: 4
    readonly property real tileWidth: (width - 8 * (columns - 1)) / columns

    FilePicker {
        visible: root.browsing
        width: parent.width
        height: Window.height - 48
        onChosen: f => {
            Wallpapers.add(f);
            root.browsing = false;
        }
        onCancelled: root.browsing = false
    }

    component Tile: Button {
        id: tile
        property string which
        property bool selected
        property real tileWidth: root.tileWidth
        width: tileWidth
        height: Math.round(tileWidth * 9 / 16) + 32
        border { width: 1; color: selected ? Theme.highlight : Theme.line }
        WallpaperThumb { x: 5; y: 5; width: parent.width - 10; height: parent.height - 37; which: tile.which }
        Label {
            x: 7; y: parent.height - 30
            width: parent.width - (remove.visible ? 36 : 14)
            height: 28
            elide: Text.ElideRight
            text: tile.which ? Wallpapers.name(tile.which) : I18n.t("choose a file")
            color: tile.selected ? Theme.ink : Theme.muted
        }
        Button {
            id: remove
            visible: Theme.customWallpapers.includes(tile.which)
            x: parent.width - 30; y: parent.height - 30; width: 28; height: 28
            onClicked: Wallpapers.remove(tile.which)
            Icon { anchors.centerIn: parent; name: "cross" }
        }
    }

    Column {
        id: options
        visible: !root.browsing
        width: parent.width
        spacing: 12

        readonly property bool gallery: root.choice === "gallery"
        SettingRow {
            name: I18n.t("wallpaper")
            Choices {
                value: options.gallery ? "gallery" : "one"
                options: [["one", "one wallpaper"], ["gallery", "gallery"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
                onChosen: v => Theme.wallpaper = v === "gallery" ? "gallery" : Theme.shown
            }
        }
        // One wallpaper: a click picks it. Gallery: a click adds it or takes it out.
        Grid {
            id: tiles
            readonly property bool gallery: options.gallery
            columns: root.columns
            spacing: 8
            Repeater {
                model: [...Wallpapers.entries.filter(e => e !== "gallery" && !(tiles.gallery && e === "plain")), ""]
                Tile {
                    id: tile
                    required property string modelData
                    which: modelData
                    selected: tiles.gallery ? Theme.gallery.includes(modelData) : root.choice === modelData
                    onClicked: {
                        if (!modelData)
                            root.browsing = true;
                        else if (!tiles.gallery)
                            Theme.wallpaper = modelData;
                        else
                            Theme.gallery = selected ? Theme.gallery.filter(w => w !== modelData) : [...Theme.gallery, modelData];
                    }
                    Rectangle {
                        visible: tiles.gallery && tile.selected
                        x: parent.width - 26; y: 10
                        width: 16; height: 16
                        color: Theme.highlight
                        Icon { anchors.centerIn: parent; name: "check"; color: Theme.base }
                    }
                }
            }
        }
        SliderRow { visible: options.gallery; name: I18n.t("change every"); min: 5; max: 240; step: 5; value: Theme.galleryMinutes; text: value + " min"; onMoved: v => Theme.galleryMinutes = v }

        // Plain: its color.
        Divider { visible: root.choice === "plain" }
        Label { visible: root.choice === "plain"; text: I18n.t("color"); color: Theme.faint }
        Row {
            visible: root.choice === "plain"
            spacing: 16
            ColorGrid {
                colors: Theme.darkPalette
                selected: Theme.plainColor
                onPicked: c => Theme.plainColor = c
            }
            Field {
                width: 110
                height: 36
                placeholder: "#rrggbb"
                value: Theme.plainColor
                valid: s => /^#[0-9a-f]{6}$/i.test(s)
                onAccepted: s => Theme.plainColor = s.toLowerCase()
            }
        }

        // A picture: how it is drawn.
        readonly property bool picture: root.choice !== "plain" && root.choice !== "gallery"
        Divider { visible: parent.picture }
        Item {
            visible: parent.picture
            width: parent.width
            height: 20
            Label { text: I18n.t("adjustments"); color: Theme.faint }
            Button {
                visible: Theme.adjustments[root.choice] !== undefined
                anchors.right: parent.right
                width: reset.implicitWidth + 16
                height: 22
                onClicked: Theme.resetAdjustment()
                Label { id: reset; anchors.centerIn: parent; text: I18n.t("reset"); color: Theme.muted }
            }
        }
        // Bundled wallpapers come drawn in both styles; images take it from the dithering.
        SettingRow {
            visible: parent.picture && (!root.choice.startsWith("/") || root.adjustment.dither !== "no")
            name: I18n.t("style")
            Choices {
                value: root.adjustment.style
                options: ["dots", "pixels"].map(o => ({ value: o, name: I18n.t(o) }))
                onChosen: v => Theme.adjust("style", v)
            }
        }
        SettingRow {
            visible: parent.picture
            name: I18n.t("dithering")
            Choices {
                value: root.adjustment.dither
                options: [["no", "as is"], ["color", "one color"], ["multi", "multicolor"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
                onChosen: v => Theme.adjust("dither", v)
            }
        }
        SettingRow {
            visible: parent.picture && root.adjustment.dither === "color"
            name: I18n.t("color")
            Row {
                spacing: 8
                Choices {
                    value: root.adjustment.color
                    options: [["light", "light"], ["accent", "accent"]].map(o => ({ value: o[0], name: I18n.t(o[1]) }))
                    onChosen: v => Theme.adjust("color", v)
                }
                Field {
                    width: 110
                    placeholder: "#rrggbb"
                    value: root.adjustment.color.startsWith("#") ? root.adjustment.color : ""
                    valid: s => s === "" || /^#[0-9a-f]{6}$/i.test(s)
                    onAccepted: s => Theme.adjust("color", s || "light")
                }
            }
        }
        SliderRow { visible: parent.picture && root.adjustment.dither === "multi"; name: I18n.t("shades"); min: 2; max: 8; step: 1; value: root.adjustment.shades; onMoved: v => Theme.adjust("shades", v) }
        SliderRow { visible: parent.picture && root.adjustment.dither !== "no"; name: I18n.t("dot size"); min: 1; max: 8; step: 1; value: root.adjustment.dotSize; text: value + " px"; onMoved: v => Theme.adjust("dotSize", v) }
        SliderRow { visible: parent.picture && root.adjustment.dither !== "no"; name: I18n.t("contrast"); min: 0.5; max: 2.5; step: 0.05; value: root.adjustment.contrast; text: Math.round(value * 100) + "%"; onMoved: v => Theme.adjust("contrast", v) }
        SliderRow { visible: parent.picture; name: I18n.t("opacity"); value: root.adjustment.opacity; step: 0.02; text: Math.round(value * 100) + "%"; onMoved: v => Theme.adjust("opacity", v) }
        // At actual size, as scaling it down would misrepresent the dithering.
        Item {
            visible: parent.picture && root.adjustment.dither !== "no"
            width: parent.width
            height: 150
            clip: true
            DitheredImage {
                width: Screen.width
                height: Screen.height
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                image: Wallpapers.path(root.choice, width)
                adjustment: root.adjustment
            }
        }
    }
}
