import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Color")
    subtitle: Theme.dark ? qsTr("Dark appearance") : qsTr("Light appearance")

    // Apple system colours: name, light, dark
    readonly property var systemColors: [
        [qsTr("Red"), "#ff3b30", "#ff453a"], [qsTr("Orange"), "#ff9500", "#ff9f0a"],
        [qsTr("Yellow"), "#ffcc00", "#ffd60a"], [qsTr("Green"), "#34c759", "#30d158"],
        [qsTr("Mint"), "#00c7be", "#63e6e2"], [qsTr("Teal"), "#30b0c7", "#40c8e0"],
        [qsTr("Cyan"), "#32ade6", "#64d2ff"], [qsTr("Blue"), "#007aff", "#0a84ff"],
        [qsTr("Indigo"), "#5856d6", "#5e5ce6"], [qsTr("Purple"), "#af52de", "#bf5af2"],
        [qsTr("Pink"), "#ff2d55", "#ff375f"], [qsTr("Brown"), "#a2845e", "#ac8e68"],
        [qsTr("Gray"), "#8e8e93", "#8e8e93"]
    ]
    // macOS accent colours
    readonly property var accents: [
        [qsTr("Blue"), ""], [qsTr("Purple"), "#a550a7"], [qsTr("Pink"), "#f74f9e"],
        [qsTr("Red"), "#ff5257"], [qsTr("Orange"), "#f7821b"], [qsTr("Yellow"), "#ffc600"],
        [qsTr("Green"), "#62ba46"], [qsTr("Graphite"), "#8c8c8c"]
    ]
    property int accentIndex: 0

    function setAccent(i) {
        accentIndex = i
        if (accents[i][1] === "")
            Theme.accent = Qt.binding(() => Theme.dark ? "#0a84ff" : "#007aff")
        else
            Theme.accent = accents[i][1]
    }

    CatalogSection {
        title: qsTr("Accent Color")

        FormRow {
            label: qsTr("Accent:")
            Repeater {
                model: page.accents
                Rectangle {
                    id: dot
                    required property var modelData
                    required property int index
                    implicitWidth: 22
                    implicitHeight: 22
                    radius: 11
                    color: modelData[1] || (Theme.dark ? "#0a84ff" : "#007aff")
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.12)
                    Rectangle {
                        visible: page.accentIndex === dot.index
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: "white"
                    }
                    TapHandler { onTapped: page.setAccent(dot.index) }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    ToolTip.text: modelData[0]
                    ToolTip.visible: hover.hovered
                    ToolTip.delay: 500
                    HoverHandler { id: hover }
                }
            }
            Label {
                text: page.accents[page.accentIndex][0]
                color: Theme.secondaryLabel
                Layout.leftMargin: 6
            }
        }
        FormRow {
            label: qsTr("Preview:")
            Button { text: qsTr("Continue"); highlighted: true }
            Switch { checked: true }
            CheckBox { checked: true }
            Slider { value: 0.6; Layout.preferredWidth: 140 }
        }
    }

    CatalogSection {
        title: qsTr("System Colors")

        FormRow {
            wide: true
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.bottomMargin: 12
                spacing: 12
                Repeater {
                    model: page.systemColors
                    Column {
                        id: swatch
                        required property var modelData
                        readonly property string hex: Theme.dark ? modelData[2] : modelData[1]
                        spacing: 4
                        Rectangle {
                            width: 76
                            height: 48
                            radius: 10
                            color: swatch.hex
                        }
                        Label { text: swatch.modelData[0]; font: Theme.smallEmphasized }
                        Label {
                            text: swatch.hex.toUpperCase()
                            font: Typography.custom(11, Font.Normal, false, { "tnum": 1 })
                            color: Theme.secondaryLabel
                        }
                    }
                }
            }
        }
    }

    CatalogSection {
        title: qsTr("Labels")

        FormRow { label: qsTr("Primary"); Label { text: qsTr("The quick brown fox"); color: Theme.label } }
        FormRow { label: qsTr("Secondary"); Label { text: qsTr("The quick brown fox"); color: Theme.secondaryLabel } }
        FormRow { label: qsTr("Tertiary"); Label { text: qsTr("The quick brown fox"); color: Theme.tertiaryLabel } }
        FormRow { label: qsTr("Link"); Label { text: qsTr("apple.com/design"); color: Theme.accent; font.underline: linkHover.hovered; HoverHandler { id: linkHover; cursorShape: Qt.PointingHandCursor } } }
    }

    CatalogSection {
        title: qsTr("Fills")

        FormRow {
            wide: true
            Repeater {
                model: [
                    [qsTr("Primary"), Theme.fill], [qsTr("Secondary"), Theme.secondaryFill],
                    [qsTr("Tertiary"), Theme.tertiaryFill], [qsTr("Quaternary"), Theme.quaternaryFill]
                ]
                Column {
                    id: fill
                    required property var modelData
                    spacing: 4
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    Layout.rightMargin: 4
                    Rectangle { width: 92; height: 40; radius: 10; color: fill.modelData[1] }
                    Label { text: fill.modelData[0]; font: Theme.small; color: Theme.secondaryLabel }
                }
            }
        }
    }
}
