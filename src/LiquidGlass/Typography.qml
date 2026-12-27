pragma Singleton
import QtQuick

// Apple's text styles (iOS and iPadOS, default size), set in SF Pro when it is
// installed, otherwise in Inter, which ships with this module (SIL OFL 1.1).
//
//     Text { font: Typography.body; text: "Library" }
//     Text { font: Typography.font(Typography.Headline) }
//
// What makes text look like Apple's, besides the typeface:
// - optical size: Text cuts below 20 px, Display cuts above (the opsz axis);
// - tracking that depends on the size: tighter in the middle range, looser
//   for small captions;
// - no hinting, so glyphs keep their designed shapes and fractional advances,
//   as on macOS. Use it with native text rendering (see README).
QtObject {
    id: root

    enum Style {
        LargeTitle, Title1, Title2, Title3, Headline, Body, Callout,
        Subheadline, Footnote, Caption1, Caption2
    }

    // 1.0 = iOS sizes (body 17 px). macOS uses about 0.77 (body 13 px).
    property real scale: 1.0

    readonly property FontLoader _inter: FontLoader { source: "fonts/InterVariable.ttf" }
    readonly property FontLoader _interItalic: FontLoader { source: "fonts/InterVariable-Italic.ttf" }

    // The family in use, and whether it is SF Pro.
    readonly property string family: usesSFPro ? _sfFamily : (_inter.name || "Inter Variable")
    readonly property bool usesSFPro: _sfFamily !== ""
    readonly property string _sfFamily: {
        const families = Qt.fontFamilies()
        for (const f of ["SF Pro", "SF Pro Text", ".SF NS", "SF NS"]) {
            if (families.indexOf(f) >= 0)
                return f
        }
        return ""
    }

    // size (px), weight, SF tracking (pt at that size)
    readonly property var _styles: [
        [34, Font.Bold,     0.40],   // LargeTitle
        [28, Font.Bold,     0.38],   // Title1
        [22, Font.Bold,    -0.26],   // Title2
        [20, Font.DemiBold, -0.45],  // Title3
        [17, Font.DemiBold, -0.43],  // Headline
        [17, Font.Normal,  -0.43],   // Body
        [16, Font.Normal,  -0.31],   // Callout
        [15, Font.Normal,  -0.23],   // Subheadline
        [13, Font.Normal,  -0.08],   // Footnote
        [12, Font.Normal,   0.00],   // Caption1
        [11, Font.Normal,   0.06]    // Caption2
    ]

    // Tracking in pixels for a size in pixels.
    function tracking(px) {
        if (usesSFPro) {
            // Apple's own values, interpolated by size.
            let best = _styles[0]
            for (const s of _styles)
                if (Math.abs(s[0] - px) < Math.abs(best[0] - px))
                    best = s
            return best[2] * px / best[0]
        }
        // Inter's "dynamic metrics" (rsms.me/inter/dynmetrics).
        return (-0.0223 + 0.185 * Math.exp(-0.1745 * px)) * px
    }

    // A font of any size and weight with the same treatment as the styles.
    // `features`: OpenType features, e.g. { "tnum": 1 } for tabular figures.
    function custom(px, weight, italic, features) {
        const size = Math.round(px * 10) / 10
        return Qt.font({
            family: italic && !usesSFPro ? (_interItalic.name || family) : family,
            pixelSize: size,
            weight: weight ?? Font.Normal,
            italic: !!italic && usesSFPro,
            letterSpacing: tracking(size),
            hintingPreference: Font.PreferNoHinting,
            kerning: true,
            features: features ?? {},
            // Text cuts up to 20 px, then towards Display (Inter's opsz: 14..32).
            variableAxes: usesSFPro ? {} : { "opsz": Math.max(14, Math.min(32, size)) }
        })
    }

    function font(style, weight, features) {
        const s = _styles[style]
        return custom(s[0] * scale, weight ?? s[1], false, features)
    }

    readonly property font largeTitle: font(Typography.LargeTitle)
    readonly property font title1: font(Typography.Title1)
    readonly property font title2: font(Typography.Title2)
    readonly property font title3: font(Typography.Title3)
    readonly property font headline: font(Typography.Headline)
    readonly property font body: font(Typography.Body)
    readonly property font callout: font(Typography.Callout)
    readonly property font subheadline: font(Typography.Subheadline)
    readonly property font footnote: font(Typography.Footnote)
    readonly property font caption1: font(Typography.Caption1)
    readonly property font caption2: font(Typography.Caption2)
}
