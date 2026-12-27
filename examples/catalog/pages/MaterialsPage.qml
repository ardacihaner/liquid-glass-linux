import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

// The glass material on its own: a draggable lens over a photo, with every
// parameter of GlassMaterial on a slider, next to the clear variant.
CatalogPage {
    id: page
    title: qsTr("Materials")
    subtitle: qsTr("Regular and clear Liquid Glass")

    // Defaults of the regular lens, for Restore Defaults
    readonly property var defaults: ({
        refraction: 26, bezel: 24, dispersion: 0.15, blur: 8, saturation: 1.6,
        tintAlpha: 0.16, specular: 0.7, radius: 48, adaptive: true
    })
    function restore() {
        refractionControl.value = defaults.refraction
        bezelControl.value = defaults.bezel
        dispersionControl.value = defaults.dispersion
        blurControl.value = defaults.blur
        saturationControl.value = defaults.saturation
        tintAlphaControl.value = defaults.tintAlpha
        specularControl.value = defaults.specular
        cornerRadiusControl.value = defaults.radius
        adaptiveControl.checked = defaults.adaptive
    }

    GlassMaterial {
        id: regular
        refraction: refractionControl.value
        bezel: bezelControl.value
        dispersion: dispersionControl.value
        blur: blurControl.value
        saturation: saturationControl.value
        tint: Qt.rgba(1, 1, 1, tintAlphaControl.value)
        darkTint: Qt.rgba(0.06, 0.06, 0.08, tintAlphaControl.value + 0.12)
        adaptive: adaptiveControl.checked
        specular: specularControl.value
    }

    GlassMaterial {
        id: clear
        refraction: 30
        bezel: 26
        dispersion: 0.3
        blur: 0
        frost: 0
        saturation: 1.2
        brightness: 1.0
        adaptive: false
        tint: Qt.rgba(0, 0, 0, 0.12)
        darkTint: tint
        specular: 1.0
        edgeLight: 0.2
    }

    // Full width, under the sidebar too
    stageHeight: 400
    stage: [
        Item {
            id: scene
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#ff5e62" }
                    GradientStop { position: 0.5; color: "#7b4397" }
                    GradientStop { position: 1; color: "#2193b0" }
                }
            }
            Image {
                anchors.fill: parent
                source: page.image
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 2400
                asynchronous: true
            }
            // Stripes and type show the refraction.
            Column {
                x: page.inset
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text {
                    text: qsTr("Liquid Glass")
                    font: Typography.custom(64, Font.Bold)
                    color: "white"
                }
                Row {
                    spacing: 10
                    Repeater {
                        model: 14
                        Rectangle { width: 4; height: 40; radius: 2; color: Qt.rgba(1, 1, 1, 0.85) }
                    }
                }
            }
        },

        LiquidGlass {
            id: lens
            source: scene
            material: regular
            x: page.inset + 260
            y: 90
            width: 300
            height: 120
            radius: Math.min(cornerRadiusControl.value, height / 2)

            Text {
                anchors.centerIn: parent
                text: qsTr("Regular")
                font: Typography.custom(17, Font.DemiBold)
                color: "white"
            }
            DragHandler { target: lens }
            HoverHandler { cursorShape: Qt.OpenHandCursor }
        },

        LiquidGlass {
            id: clearLens
            source: scene
            material: clear
            x: page.inset + 620
            y: 210
            width: 160
            height: 160

            Text {
                anchors.centerIn: parent
                text: qsTr("Clear")
                font: Typography.custom(17, Font.DemiBold)
                color: "white"
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.25)
            }
            DragHandler { target: clearLens }
            HoverHandler { cursorShape: Qt.OpenHandCursor }
        }
    ]

    CatalogSection {
        title: qsTr("Lens")
        footer: qsTr("Drag the lenses over the photo.")

        FormRow { label: qsTr("Refraction:"); ValueSlider { id: refractionControl; from: 0; to: 60; value: 26; unit: "px" } }
        FormRow { label: qsTr("Bezel:"); ValueSlider { id: bezelControl; from: 4; to: 60; value: 24; unit: "px" } }
        FormRow { label: qsTr("Dispersion:"); ValueSlider { id: dispersionControl; from: 0; to: 1; value: 0.15; decimals: 2 } }
        FormRow { label: qsTr("Blur:"); ValueSlider { id: blurControl; from: 0; to: 40; value: 8; unit: "px" } }
        FormRow { label: qsTr("Saturation:"); ValueSlider { id: saturationControl; from: 0; to: 3; value: 1.6; decimals: 1 } }
        FormRow { label: qsTr("Tint:"); ValueSlider { id: tintAlphaControl; from: 0; to: 0.8; value: 0.16; decimals: 2 } }
        FormRow { label: qsTr("Specular:"); ValueSlider { id: specularControl; from: 0; to: 2; value: 0.7; decimals: 1 } }
        FormRow { label: qsTr("Corner radius:"); ValueSlider { id: cornerRadiusControl; from: 0; to: 60; value: 48; unit: "px" } }
        FormRow {
            label: qsTr("Adaptive tint")
            detail: qsTr("Follows the backdrop")
            trailing: true
            Switch { id: adaptiveControl; checked: true }
        }
        FormRow {
            trailing: true
            Button { text: qsTr("Restore Defaults"); onClicked: page.restore() }
        }
    }

    CatalogSection {
        title: qsTr("Variants")

        FormRow {
            label: qsTr("Regular")
            detail: qsTr("Controls and navigation")
            trailing: true
            Label { text: qsTr("Blur %1 px").arg(blurControl.value.toFixed(0)); color: Theme.secondaryLabel }
        }
        FormRow {
            label: qsTr("Clear")
            detail: qsTr("Over photos and video")
            trailing: true
            Label { text: qsTr("Blur 0 px"); color: Theme.secondaryLabel }
        }
    }
}
