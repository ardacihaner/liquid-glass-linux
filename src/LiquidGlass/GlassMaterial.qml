import QtQuick

// The look of a piece of glass. One material can be shared by many glass
// items, so that a whole window changes together.
QtObject {
    // Refraction along the rim, in pixels. Negative values bend inwards.
    property real refraction: 26
    // Width of the curved rim, in pixels.
    property real bezel: 24
    // Chromatic spread of the refraction, 0..1.
    property real dispersion: 0.15

    // Blur radius of the backdrop, in pixels (0..64).
    property real blur: 8
    // Mix of the sharp (0) and the blurred (1) backdrop.
    property real frost: 1

    property real saturation: 1.6
    property real brightness: 1.04

    // Tint over light backdrops, and always when not adaptive.
    property color tint: Qt.rgba(1, 1, 1, 0.16)
    // Tint over dark backdrops.
    property color darkTint: Qt.rgba(0.06, 0.06, 0.08, 0.28)
    // Pick the tint from the luminance of the backdrop.
    property bool adaptive: true

    // Colours that grey content (labels, symbolic icons) takes over dark and
    // over light backdrops, when adaptive.
    property color lightContent: Qt.rgba(1, 1, 1, 0.96)
    property color darkContent: Qt.rgba(0, 0, 0, 0.82)

    // Specular rim highlight and the angle of the light, in degrees
    // (0 = from the right, -90 = from the top).
    property real specular: 0.7
    property real lightAngle: -60
    // Constant highlight on the outermost pixel of the rim.
    property real edgeLight: 0.12
    // Darkening inside the rim.
    property real innerShadow: 0.12

    property color shadowColor: Qt.rgba(0, 0, 0, 0.22)
    property real shadowRadius: 22
    property real shadowOffset: 8

    // Extra space around the shapes that the effect needs.
    readonly property real padding: Math.ceil(Math.max(Math.abs(refraction) + 2,
                                                       shadowRadius + Math.abs(shadowOffset)))
}
