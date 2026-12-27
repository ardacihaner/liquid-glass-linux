import QtQuick

// A rounded rectangle (a capsule by default) of liquid glass. Place it above
// `source`, not inside it. Children are drawn on top of the glass.
//
//     Flickable { id: page; anchors.fill: parent; ... }
//     LiquidGlass {
//         source: page
//         width: 320; height: 52
//         Label { anchors.centerIn: parent; text: "Library" }
//     }
Item {
    id: root

    property Item source
    property real radius: Math.min(width, height) / 2
    property GlassMaterial material: GlassMaterial {}
    // What shows where `source` is transparent. Defaults to the window colour.
    property alias backdropColor: effect.backdropColor
    // Grey content follows the backdrop: light over dark, dark over light.
    // Only with an adaptive material.
    property bool adaptiveContent: true

    default property alias content: contentItem.data

    readonly property real _pad: material.padding

    GlassRegion {
        id: region
        item: root
        target: root.source
        margin: root._pad
    }

    GlassEffect {
        id: effect
        x: -root._pad
        y: -root._pad
        z: -1
        width: root.width + 2 * root._pad
        height: root.height + 2 * root._pad
        source: root.source
        material: root.material
        shapes: [{ x: root._pad, y: root._pad, width: root.width, height: root.height, radius: root.radius }]
        sourceRegion: region.rect
    }

    Item {
        id: contentItem
        anchors.fill: parent
        layer.enabled: root.adaptiveContent && root.material.adaptive
        layer.effect: GlassContentEffect {
            glass: effect
        }
    }
}
