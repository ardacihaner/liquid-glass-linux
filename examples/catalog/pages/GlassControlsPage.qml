import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

// Controls made of glass, floating over a photo: glass buttons, a tab bar
// and a toolbar whose items melt into each other.
CatalogPage {
    id: page
    title: qsTr("Glass Controls")
    subtitle: qsTr("Buttons, tab bars and toolbars over content")

    property int tab: 0
    property bool expanded: false
    property bool playing: false

    GlassMaterial {
        id: barMaterial
        refraction: 18
        bezel: 18
        dispersion: 0.2
        blur: 5
        saturation: 1.6
        specular: 0.85
        shadowRadius: 18
        shadowOffset: 5
    }

    stageHeight: 440
    stage: [
        Item {
            id: scene
            anchors.fill: parent
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: "#3a7bd5" }
                    GradientStop { position: 1; color: "#00d2ff" }
                }
            }
            Image {
                anchors.fill: parent
                source: page.image
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 2400
                asynchronous: true
            }
        },

        // Glass buttons
        Row {
            x: page.inset
            y: 32
            spacing: 14
            GlassButton { source: scene; text: qsTr("Glass") }
            GlassButton { source: scene; text: qsTr("Prominent"); prominent: true }
            GlassButton { source: scene; iconName: page.playing ? "media-playback-pause" : "media-playback-start"; onClicked: page.playing = !page.playing }
            GlassButton { source: scene; iconName: "love"; prominent: true; tintColor: Theme.red }
            GlassButton { source: scene; iconName: "emblem-shared-symbolic" }
            GlassButton { source: scene; text: qsTr("Disabled"); enabled: false }
        },

        // Toolbar: items merge when they come close.
        GlassContainer {
            id: morph
            source: scene
            material: barMaterial
            spacing: mergeControl.value
            x: page.inset
            y: 116
            width: 440
            height: 52

            GlassShape {
                id: primary
                width: 52
                height: 52
                ToolButton {
                    anchors.centerIn: parent
                    icon.name: page.expanded ? "window-close" : "list-add"
                    icon.color: "white"
                    onClicked: page.expanded = !page.expanded
                }
            }
            Repeater {
                model: ["camera-photo", "document-new", "mail-send"]
                GlassShape {
                    required property string modelData
                    required property int index
                    width: 52
                    height: 52
                    x: page.expanded ? (index + 1) * 64 : 0
                    scale: page.expanded ? 1 : 0.6
                    Behavior on x { SpringAnimation { spring: 3.2; damping: 0.36; epsilon: 0.25 } }
                    Behavior on scale { SpringAnimation { spring: 3.2; damping: 0.36; epsilon: 0.005 } }
                    ToolButton {
                        anchors.centerIn: parent
                        opacity: page.expanded ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        icon.name: modelData
                        icon.color: "white"
                    }
                }
            }
        },

        // Tab bar, as on iOS 26: a capsule of tabs and a separate search button
        GlassContainer {
            source: scene
            material: barMaterial
            spacing: 12
            x: page.inset
            y: 440 - 96
            width: 420
            height: 64

            GlassShape {
                id: tabsShape
                width: 340
                height: 64

                // Selected tab
                Rectangle {
                    x: 6 + page.tab * (tabsShape.width - 12) / 4
                    y: 6
                    width: (tabsShape.width - 12) / 4
                    height: tabsShape.height - 12
                    radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.16)
                    Behavior on x { SpringAnimation { spring: 3.5; damping: 0.38; epsilon: 0.25 } }
                }
                Row {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: [
                            { text: qsTr("Library"), icon: "media-album-cover" },
                            { text: qsTr("For You"), icon: "starred-symbolic" },
                            { text: qsTr("Albums"), icon: "view-grid" },
                            { text: qsTr("Places"), icon: "globe" }
                        ]
                        Item {
                            id: tabItem
                            required property var modelData
                            required property int index
                            width: (tabsShape.width - 12) / 4
                            height: 52
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                IconImage {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: tabItem.modelData.icon
                                    sourceSize: Qt.size(20, 20)
                                    color: page.tab === tabItem.index ? Theme.accent : "white"
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tabItem.modelData.text
                                    font: Typography.custom(10, Font.DemiBold)
                                    color: page.tab === tabItem.index ? Theme.accent : "white"
                                }
                            }
                            TapHandler { onTapped: page.tab = tabItem.index }
                        }
                    }
                }
            }
            GlassShape {
                x: tabsShape.width + 16
                width: 64
                height: 64
                IconImage {
                    anchors.centerIn: parent
                    name: "edit-find"
                    sourceSize: Qt.size(22, 22)
                    color: "white"
                }
            }
        }
    ]

    CatalogSection {
        title: qsTr("Toolbar")

        FormRow {
            label: qsTr("Expanded")
            trailing: true
            Switch { checked: page.expanded; onToggled: page.expanded = checked }
        }
        FormRow {
            label: qsTr("Merge distance:")
            ValueSlider { id: mergeControl; from: 0; to: 40; value: 18; unit: "px" }
        }
    }

    CatalogSection {
        title: qsTr("Tab Bar")

        FormRow {
            label: qsTr("Selected tab:")
            TabBar {
                currentIndex: page.tab
                onCurrentIndexChanged: page.tab = currentIndex
                Layout.preferredWidth: 360
                TabButton { text: qsTr("Library") }
                TabButton { text: qsTr("For You") }
                TabButton { text: qsTr("Albums") }
                TabButton { text: qsTr("Places") }
            }
        }
    }
}
