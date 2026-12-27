import QtQuick
import QtQuick.Controls
import LiquidGlass

ApplicationWindow {
    id: window
    width: 960
    height: 680
    visible: true
    title: "@TITLE@"
    color: "#f2f2f7"
    font: Typography.body

    // Labels on glass are drawn white; the glass turns them dark over
    // bright backdrops.
    readonly property color glassLabel: "#f5f5f7"

    GlassMaterial { id: glass }

    // Everything the glass shows must be inside its source item.
    Flickable {
        id: content
        anchors.fill: parent
        contentHeight: column.height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { }

        Column {
            id: column
            width: content.width
            padding: 24
            topPadding: 88
            bottomPadding: 112
            spacing: 4

            Text {
                text: window.title
                font: Typography.largeTitle
                color: "#1d1d1f"
            }
            Text {
                text: qsTr("%n items", "", cards.count)
                font: Typography.subheadline
                color: "#6e6e73"
                bottomPadding: 16
            }

            Flow {
                width: column.width - column.leftPadding - column.rightPadding
                spacing: 16
                readonly property int columns: Math.max(1, Math.floor((width + spacing) / 236))
                readonly property real cell: (width - (columns - 1) * spacing) / columns

                Repeater {
                    id: cards
                    model: ["Aurora", "Coral", "Lagoon", "Meadow", "Dune", "Orchid",
                            "Glacier", "Ember", "Moss", "Dusk", "Citrus", "Tide"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: parent.cell
                        height: width * 0.66
                        radius: 18
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.hsva((index * 0.083) % 1, 0.55, 0.98, 1) }
                            GradientStop { position: 1; color: Qt.hsva((index * 0.083 + 0.12) % 1, 0.8, 0.7, 1) }
                        }
                        Text {
                            anchors { left: parent.left; bottom: parent.bottom; margins: 16 }
                            text: modelData
                            font: Typography.headline
                            color: "white"
                        }
                    }
                }
            }
        }
    }

    component GlassButton: ToolButton {
        id: button
        implicitWidth: 44
        implicitHeight: 44
        icon.width: 20
        icon.height: 20
        icon.color: window.glassLabel
        display: AbstractButton.IconOnly
        background: Rectangle {
            radius: height / 2
            color: button.down ? Qt.rgba(1, 1, 1, 0.22)
                 : button.hovered ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
        }
    }

    // Toolbar: shapes in one container melt together when they come close.
    GlassContainer {
        id: toolbar
        source: content
        material: glass
        x: 16
        y: 16
        width: window.width - 32
        height: 52

        GlassShape {
            width: 52
            height: 52
            GlassButton {
                anchors.centerIn: parent
                icon.name: "go-previous"
                ToolTip.text: qsTr("Back")
                ToolTip.visible: hovered
            }
        }

        GlassShape {
            x: toolbar.width - width
            width: 100
            height: 52
            Row {
                anchors.centerIn: parent
                spacing: 2
                GlassButton {
                    icon.name: "list-add"
                    ToolTip.text: qsTr("Add")
                    ToolTip.visible: hovered
                }
                GlassButton {
                    icon.name: "view-more-horizontal-symbolic"
                    ToolTip.text: qsTr("More")
                    ToolTip.visible: hovered
                }
            }
        }
    }

    // Search field
    LiquidGlass {
        source: content
        material: glass
        width: Math.min(420, window.width - 32)
        height: 52
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20

        TextField {
            anchors.fill: parent
            leftPadding: 22
            rightPadding: 22
            placeholderText: qsTr("Search")
            placeholderTextColor: Qt.rgba(1, 1, 1, 0.7)
            color: window.glassLabel
            font: Typography.body
            background: null
        }
    }
}
