import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Sliders and Progress")
    subtitle: qsTr("Sliders, progress bars and activity indicators")

    // macOS activity indicator: twelve fading bars
    component Spinner: Item {
        id: spinner
        property bool running: true
        property real size: 20
        implicitWidth: size
        implicitHeight: size
        Repeater {
            model: 12
            Rectangle {
                required property int index
                x: spinner.size / 2 - width / 2
                y: 0
                width: spinner.size * 0.09
                height: spinner.size * 0.28
                radius: width / 2
                color: Theme.label
                opacity: 0.18 + 0.82 * (((index - ticker.step + 12) % 12) / 11)
                transform: Rotation {
                    origin.x: width / 2
                    origin.y: spinner.size / 2
                    angle: index * 30
                }
            }
        }
        Timer {
            id: ticker
            property int step: 0
            interval: 80
            repeat: true
            running: spinner.running && spinner.visible
            onTriggered: step = (step + 1) % 12
        }
    }

    CatalogSection {
        title: qsTr("Sliders")

        FormRow {
            label: qsTr("Volume:")
            IconImage { name: "audio-volume-low"; sourceSize: Qt.size(16, 16); color: Theme.secondaryLabel }
            Slider { id: volume; value: 0.6; Layout.fillWidth: true }
            IconImage { name: "audio-volume-high"; sourceSize: Qt.size(16, 16); color: Theme.secondaryLabel }
        }
        FormRow {
            label: qsTr("Brightness:")
            ValueSlider { from: 0; to: 100; value: 72; unit: "%" }
        }
        FormRow {
            label: qsTr("Stepped:")
            ColumnLayout {
                spacing: 2
                Layout.fillWidth: true
                Slider {
                    id: stepped
                    from: 0
                    to: 6
                    stepSize: 1
                    snapMode: Slider.SnapAlways
                    value: 2
                    Layout.fillWidth: true
                }
                // Tick marks
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 14
                    Repeater {
                        model: 7
                        Column {
                            required property int index
                            x: stepped.leftPadding + 11 + index * (stepped.availableWidth - 22) / 6 - width / 2
                            spacing: 1
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 1.5; height: 5; radius: 1; color: Theme.tertiaryLabel }
                        }
                    }
                }
            }
            Label {
                text: [qsTr("Never"), qsTr("1 min"), qsTr("2 min"), qsTr("5 min"), qsTr("10 min"), qsTr("30 min"), qsTr("1 h")][stepped.value]
                color: Theme.secondaryLabel
                Layout.preferredWidth: 52
            }
        }
        FormRow {
            label: qsTr("Disabled:")
            Slider { value: 0.4; enabled: false; Layout.fillWidth: true }
        }
    }

    CatalogSection {
        title: qsTr("Progress")

        FormRow {
            label: qsTr("Copying:")
            ProgressBar {
                id: copying
                Layout.fillWidth: true
                NumberAnimation on value {
                    from: 0; to: 1; duration: 6000; loops: Animation.Infinite
                }
            }
            Label {
                text: Math.round(copying.value * 100) + " %"
                font: Typography.custom(13, Font.Normal, false, { "tnum": 1 })
                color: Theme.secondaryLabel
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: 52
            }
        }
        FormRow {
            label: qsTr("Determinate:")
            ProgressBar { Layout.fillWidth: true; value: volume.value }
        }
        FormRow {
            label: qsTr("Indeterminate:")
            ProgressBar { Layout.fillWidth: true; indeterminate: true }
        }
        FormRow {
            label: qsTr("Activity:")
            Spinner { }
            Spinner { size: 32 }
            Label { text: qsTr("Connecting…"); color: Theme.secondaryLabel; Layout.leftMargin: 6 }
        }
    }
}
