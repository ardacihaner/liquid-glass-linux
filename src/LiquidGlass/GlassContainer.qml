import QtQuick

// Holds up to four GlassShape items that are drawn as one piece of glass, so
// that shapes closer than `spacing` melt into each other. Size the container
// to enclose its shapes; place it above `source`, not inside it.
Item {
    id: root

    property Item source
    property GlassMaterial material: GlassMaterial {}
    // What shows where `source` is transparent. Defaults to the window colour.
    property alias backdropColor: effect.backdropColor
    // Distance below which shapes merge, in pixels.
    property real spacing: 20
    // Grey content of the shapes follows the backdrop. Only with an adaptive
    // material.
    property bool adaptiveContent: true

    readonly property GlassEffect _effect: effect

    readonly property real _pad: material.padding

    readonly property var _shapes: {
        const out = []
        for (let i = 0; i < children.length; ++i) {
            const c = children[i]
            if (c.isGlassShape && c.visible && c.opacity > 0)
                // Shapes scale around their centre.
                out.push({ x: c.x + c.width * (1 - c.scale) / 2 + _pad,
                           y: c.y + c.height * (1 - c.scale) / 2 + _pad,
                           width: c.width * c.scale, height: c.height * c.scale,
                           radius: c.radius * c.scale })
        }
        return out
    }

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
        blend: root.spacing
        shapes: root._shapes
        sourceRegion: region.rect
    }
}
