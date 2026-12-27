import QtQuick

// Layer effect for content on glass; see shaders/content.frag.
ShaderEffect {
    required property GlassEffect glass

    property var source
    property var backdrop: glass.backdropTexture
    property vector4d boundsUv: glass.boundsUv
    property color tint: glass.material.tint
    property color darkTint: glass.material.darkTint
    property real brightness: glass.material.brightness
    property color lightContent: glass.material.lightContent
    property color darkContent: glass.material.darkContent
    property vector4d backdropColor: glass._backdropColor
    fragmentShader: "shaders/content.frag.qsb"
}
