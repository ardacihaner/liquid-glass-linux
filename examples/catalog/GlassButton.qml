import QtQuick
import QtQuick.Controls.impl
import LiquidGlass
import LiquidGlass.Controls

// A Liquid Glass button for use over content: the HIG "glass" and
// "prominent glass" styles. It swells under the pointer and when pressed.
LiquidGlass {
    id: button

    property string text
    property string iconName
    property bool prominent: false
    property color tintColor: Theme.accent
    signal clicked()

    readonly property bool pressed: tap.pressed
    readonly property bool hovered: hover.hovered

    property GlassMaterial regularMaterial: GlassMaterial {
        refraction: 14
        bezel: 14
        dispersion: 0.25
        blur: 3
        saturation: 1.5
        tint: Qt.rgba(1, 1, 1, 0.12)
        darkTint: Qt.rgba(0.05, 0.05, 0.07, 0.22)
        specular: 0.9
        shadowRadius: 14
        shadowOffset: 4
        shadowColor: Qt.rgba(0, 0, 0, 0.2)
    }
    property GlassMaterial prominentMaterial: GlassMaterial {
        refraction: 14
        bezel: 14
        dispersion: 0.2
        blur: 6
        saturation: 1.4
        adaptive: false
        tint: Qt.rgba(button.tintColor.r, button.tintColor.g, button.tintColor.b, 0.82)
        darkTint: tint
        specular: 0.9
        shadowRadius: 16
        shadowOffset: 5
        shadowColor: Qt.rgba(0, 0, 0, 0.25)
    }

    implicitHeight: 44
    implicitWidth: text === "" ? implicitHeight : content.implicitWidth + 40
    width: implicitWidth
    height: implicitHeight
    material: prominent ? prominentMaterial : regularMaterial
    adaptiveContent: !prominent
    opacity: enabled ? 1 : 0.5

    scale: pressed ? 1.08 : hovered ? 1.03 : 1
    Behavior on scale { SpringAnimation { spring: 5; damping: 0.32; epsilon: 0.002 } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        IconImage {
            visible: button.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: button.iconName
            sourceSize: Qt.size(18, 18)
            color: "white"
        }
        Text {
            visible: button.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font: Typography.custom(15, Font.DemiBold)
            color: "white"
        }
    }

    TapHandler {
        id: tap
        onTapped: button.clicked()
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
}
