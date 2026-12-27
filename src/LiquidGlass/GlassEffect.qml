import QtQuick

// Renders liquid glass for up to four shapes over a backdrop.
//
// The item must cover the shapes plus `material.padding`. `sourceRegion` is
// this item's rectangle in the coordinates of `source`. LiquidGlass and
// GlassContainer set both up; use them instead of this item directly.
Item {
    id: root

    // The content behind the glass. It must not contain the glass itself.
    property Item source
    property rect sourceRegion
    property GlassMaterial material: GlassMaterial {}
    // [{ x, y, width, height, radius }] in item coordinates, at most 4.
    property var shapes: []
    // Distance below which shapes melt into each other, in pixels.
    property real blend: 0
    // What shows where `source` is transparent. Defaults to the window colour.
    property color backdropColor: Window.window ? Window.window.color : "transparent"
    // Premultiplied, for the shaders.
    readonly property vector4d _backdropColor: Qt.vector4d(backdropColor.r * backdropColor.a,
                                                           backdropColor.g * backdropColor.a,
                                                           backdropColor.b * backdropColor.a,
                                                           backdropColor.a)

    // For content on the glass: the backdrop texture this item samples, and
    // the shapes' bounds in its texture coordinates.
    readonly property var backdropTexture: _blurring ? blurred : sharp
    readonly property vector4d boundsUv: {
        const b = _bounds()
        return Qt.vector4d(b.x / Math.max(1, width), b.y / Math.max(1, height),
                           b.z / Math.max(1, width), b.w / Math.max(1, height))
    }

    readonly property int _count: Math.min(shapes.length, 4)
    function _shape(i) {
        if (i >= _count)
            return Qt.vector4d(-1e4, -1e4, 0, 0)
        const s = shapes[i]
        return Qt.vector4d(s.x, s.y, s.width, s.height)
    }
    function _radius(i) { return i < _count ? (shapes[i].radius ?? 0) : 0 }
    function _bounds() {
        if (_count === 0)
            return Qt.vector4d(0, 0, width, height)
        let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
        for (let i = 0; i < _count; ++i) {
            const s = shapes[i]
            x0 = Math.min(x0, s.x); y0 = Math.min(y0, s.y)
            x1 = Math.max(x1, s.x + s.width); y1 = Math.max(y1, s.y + s.height)
        }
        return Qt.vector4d(x0, y0, x1 - x0, y1 - y0)
    }

    // The backdrop under this item. Not `visible: false` and not opacity 0:
    // such a source never gets its paint node updated, so its texture would
    // keep the first sourceRect. Size 0 draws nothing.
    ShaderEffectSource {
        id: sharp
        width: 0
        height: 0
        sourceItem: root.source
        sourceRect: root.sourceRegion
        live: true
        // Mipmaps give a smooth backdrop luminance for the adaptive tint.
        mipmap: true
    }

    // Blur: horizontal and vertical Gaussian passes at a reduced resolution.
    readonly property bool _blurring: material.frost > 0 && material.blur > 0
    readonly property real _blur: Math.min(material.blur, 64)
    // Taps are R/5 apart (4 taps reach 0.8 R, sigma about 0.36 R). Downsample
    // by the largest power of two below the spacing, so taps stay 1-2 texels
    // apart; the source's mipmaps prefilter the first pass.
    readonly property real _spacing: _blur / 5
    readonly property int _down: Math.min(16, Math.pow(2, Math.floor(Math.log2(Math.max(1, _spacing)))))
    readonly property int _blurW: Math.max(1, Math.ceil(width / _down))
    readonly property int _blurH: Math.max(1, Math.ceil(height / _down))

    ShaderEffect {
        id: blurH
        width: root._blurW
        height: root._blurH
        visible: root._blurring
        property var src: sharp
        property point delta: Qt.point(root._spacing / Math.max(1, root.width), 0)
        fragmentShader: "shaders/blur.frag.qsb"
    }
    ShaderEffectSource {
        id: blurHSource
        width: 0
        height: 0
        sourceItem: root._blurring ? blurH : null
        hideSource: true
        live: true
    }
    ShaderEffect {
        id: blurV
        width: root._blurW
        height: root._blurH
        visible: root._blurring
        property var src: blurHSource
        property point delta: Qt.point(0, root._spacing / Math.max(1, root.height))
        fragmentShader: "shaders/blur.frag.qsb"
    }
    ShaderEffectSource {
        id: blurred
        width: 0
        height: 0
        sourceItem: root._blurring ? blurV : null
        hideSource: true
        live: true
        mipmap: true
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root._count > 0 && root.source !== null

        property var sharpSource: sharp
        property var blurSource: root._blurring ? blurred : sharp

        property size itemSize: Qt.size(width, height)
        property vector4d boundsUv: root.boundsUv
        property vector4d shape0: root._shape(0)
        property vector4d shape1: root._shape(1)
        property vector4d shape2: root._shape(2)
        property vector4d shape3: root._shape(3)
        property vector4d radii: Qt.vector4d(root._radius(0), root._radius(1), root._radius(2), root._radius(3))
        property real shapeCount: root._count
        property real blend: root.blend

        property real refraction: root.material.refraction
        property real bezel: root.material.bezel
        property real dispersion: root.material.dispersion
        property real frost: root._blurring ? root.material.frost : 0

        property real saturation: root.material.saturation
        property real brightness: root.material.brightness
        property color tint: root.material.tint
        property color darkTint: root.material.darkTint
        property real adaptive: root.material.adaptive ? 1 : 0

        property real specular: root.material.specular
        property point lightDir: Qt.point(Math.cos(root.material.lightAngle * Math.PI / 180),
                                          Math.sin(root.material.lightAngle * Math.PI / 180))
        property real edgeLight: root.material.edgeLight
        property real innerShadow: root.material.innerShadow

        property color shadowColor: root.material.shadowColor
        property real shadowRadius: root.material.shadowRadius
        property real shadowOffset: root.material.shadowOffset

        property vector4d backdropColor: root._backdropColor

        fragmentShader: "shaders/glass.frag.qsb"
    }
}
