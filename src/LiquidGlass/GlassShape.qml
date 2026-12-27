import QtQuick

// One shape inside a GlassContainer. Children are drawn on top of the glass.
Item {
    id: root

    readonly property bool isGlassShape: true
    // Corner radius. The default makes a capsule.
    property real radius: Math.min(width, height) / 2

    readonly property GlassEffect _effect: parent?._effect ?? null

    layer.enabled: _effect !== null && parent.adaptiveContent && _effect.material.adaptive
    layer.effect: GlassContentEffect {
        glass: root._effect
    }
}
