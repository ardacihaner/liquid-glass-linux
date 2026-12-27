import QtQuick
import QtQuick.Templates as T

T.ApplicationWindow {
    id: window
    color: Theme.windowBackground
    font: Theme.body

    // For controls this style doesn't define (they fall back to Basic)
    palette {
        accent: Theme.accent
        window: Theme.windowBackground
        windowText: Theme.label
        base: Theme.controlBackground
        alternateBase: Theme.windowBackground
        text: Theme.label
        button: Theme.dark ? "#3a3a3c" : "#e5e5ea"
        buttonText: Theme.label
        brightText: Theme.accentText
        highlight: Theme.accent
        highlightedText: Theme.accentText
        placeholderText: Theme.tertiaryLabel
        toolTipBase: Theme.controlBackground
        toolTipText: Theme.label
        light: Theme.dark ? "#48484a" : "#ffffff"
        midlight: Theme.dark ? "#3a3a3c" : "#ececf0"
        mid: Theme.dark ? "#636366" : "#c7c7cc"
        dark: Theme.dark ? "#8e8e93" : "#8e8e93"
        shadow: "#000000"
        link: Theme.accent
    }
}
