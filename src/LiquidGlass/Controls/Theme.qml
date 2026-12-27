pragma Singleton
import QtQuick
import LiquidGlass

// Colours, fonts, metrics and glass materials of the Liquid Glass style.
// Applications can read them: `import LiquidGlass.Controls`, then Theme.accent.
QtObject {
    id: theme

    // "auto" follows the system colour scheme; "light" or "dark" force one.
    property string colorScheme: "auto"
    readonly property bool dark: colorScheme === "dark"
        || (colorScheme === "auto" && Application.styleHints.colorScheme === Qt.ColorScheme.Dark)

    // Apple system colours
    property color accent: dark ? "#0a84ff" : "#007aff"
    readonly property color accentPressed: Qt.darker(accent, 1.18)
    readonly property color accentText: "#ffffff"
    readonly property color red: dark ? "#ff453a" : "#ff3b30"
    readonly property color green: dark ? "#30d158" : "#34c759"

    readonly property color label: dark ? Qt.rgba(1, 1, 1, 0.88) : Qt.rgba(0, 0, 0, 0.86)
    readonly property color secondaryLabel: dark ? Qt.rgba(0.92, 0.92, 0.96, 0.6) : Qt.rgba(0.24, 0.24, 0.26, 0.6)
    readonly property color tertiaryLabel: dark ? Qt.rgba(0.92, 0.92, 0.96, 0.3) : Qt.rgba(0.24, 0.24, 0.26, 0.3)

    readonly property color fill: dark ? Qt.rgba(0.47, 0.47, 0.5, 0.36) : Qt.rgba(0.47, 0.47, 0.5, 0.2)
    readonly property color secondaryFill: dark ? Qt.rgba(0.47, 0.47, 0.5, 0.32) : Qt.rgba(0.47, 0.47, 0.5, 0.16)
    readonly property color tertiaryFill: dark ? Qt.rgba(0.46, 0.46, 0.5, 0.24) : Qt.rgba(0.46, 0.46, 0.5, 0.12)
    readonly property color quaternaryFill: dark ? Qt.rgba(0.46, 0.46, 0.5, 0.18) : Qt.rgba(0.45, 0.45, 0.5, 0.08)
    readonly property color separator: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.1)
    readonly property color border: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.16)

    readonly property color windowBackground: dark ? "#1c1c1e" : "#f5f5f7"
    readonly property color controlBackground: dark ? "#2c2c2e" : "#ffffff"
    readonly property color groupBackground: dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.7)
    // Selected segment, switch and slider knobs
    readonly property color raised: dark ? "#636366" : "#ffffff"
    readonly property color focusRing: Qt.rgba(accent.r, accent.g, accent.b, 0.5)
    readonly property color selection: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.45 : 0.28)
    readonly property color dim: Qt.rgba(0, 0, 0, dark ? 0.4 : 0.22)

    // macOS text sizes
    readonly property font body: Typography.custom(13)
    readonly property font emphasized: Typography.custom(13, Font.DemiBold)
    readonly property font small: Typography.custom(11)
    readonly property font smallEmphasized: Typography.custom(11, Font.DemiBold)
    readonly property font headline: Typography.custom(15, Font.Bold)
    readonly property font title: Typography.custom(22, Font.Bold)

    readonly property real controlHeight: 28
    readonly property real smallRadius: 6
    readonly property real fieldRadius: 8
    readonly property real menuRadius: 14
    readonly property real dialogRadius: 24
    readonly property int animation: 160

    // Glass of menus, pop-ups and tool tips: dense, so text stays legible.
    readonly property GlassMaterial popupMaterial: GlassMaterial {
        refraction: 16
        bezel: 16
        dispersion: 0.1
        blur: 26
        frost: 1
        saturation: 1.8
        adaptive: false
        tint: theme.dark ? Qt.rgba(0.12, 0.12, 0.13, 0.66) : Qt.rgba(0.985, 0.985, 0.99, 0.64)
        darkTint: tint
        specular: 0.5
        edgeLight: theme.dark ? 0.1 : 0.16
        innerShadow: 0.06
        shadowColor: Qt.rgba(0, 0, 0, theme.dark ? 0.45 : 0.2)
        shadowRadius: 28
        shadowOffset: 10
    }

    // Glass of dialogs and sheets
    readonly property GlassMaterial dialogMaterial: GlassMaterial {
        refraction: 22
        bezel: 22
        dispersion: 0.12
        blur: 30
        frost: 1
        saturation: 1.8
        adaptive: false
        tint: theme.dark ? Qt.rgba(0.14, 0.14, 0.15, 0.74) : Qt.rgba(0.99, 0.99, 0.995, 0.72)
        darkTint: tint
        specular: 0.6
        edgeLight: theme.dark ? 0.1 : 0.16
        innerShadow: 0.06
        shadowColor: Qt.rgba(0, 0, 0, theme.dark ? 0.5 : 0.25)
        shadowRadius: 40
        shadowOffset: 14
    }

    // Clear glass of pressed slider and switch knobs: a lens over the track.
    readonly property GlassMaterial knobMaterial: GlassMaterial {
        refraction: 12
        bezel: 12
        dispersion: 0.35
        blur: 0
        frost: 0
        saturation: 1.3
        brightness: 1.06
        adaptive: false
        tint: Qt.rgba(1, 1, 1, 0.06)
        darkTint: tint
        specular: 1.1
        edgeLight: 0.25
        innerShadow: 0.1
        shadowColor: Qt.rgba(0, 0, 0, 0.18)
        shadowRadius: 10
        shadowOffset: 3
    }
}
