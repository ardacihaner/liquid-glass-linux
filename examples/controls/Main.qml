import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import LiquidGlass
import LiquidGlass.Controls

ApplicationWindow {
    id: window

    property bool dark: false
    property string openOnStart: ""
    property url image

    width: 1040
    height: 760
    visible: true
    title: "Controls"

    Component.onCompleted: Theme.colorScheme = dark ? "dark" : "light"
    Timer {
        running: window.openOnStart !== ""
        interval: 300
        onTriggered: {
            if (window.openOnStart === "menu")
                moreMenu.popup(moreButton, 0, moreButton.height + 4)
            else if (window.openOnStart === "combo")
                sortBox.popup.open()
            else if (window.openOnStart === "dialog")
                trashDialog.open()
        }
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            spacing: 6
            ToolButton { icon.name: "sidebar-show-symbolic"; ToolTip.text: qsTr("Show Sidebar"); ToolTip.visible: hovered; ToolTip.delay: 600 }
            ToolButton { icon.name: "go-previous"; ToolTip.text: qsTr("Back"); ToolTip.visible: hovered; ToolTip.delay: 600 }
            ToolButton { icon.name: "go-next"; enabled: false }
            Item { Layout.fillWidth: true }
            TabBar {
                Layout.preferredWidth: 300
                currentIndex: 2
                TabButton { text: qsTr("Day") }
                TabButton { text: qsTr("Week") }
                TabButton { text: qsTr("Month") }
                TabButton { text: qsTr("Year") }
            }
            Item { Layout.fillWidth: true }
            ToolButton { icon.name: "edit-find"; ToolTip.text: qsTr("Search"); ToolTip.visible: hovered; ToolTip.delay: 600 }
            ToolButton {
                id: moreButton
                icon.name: "view-more-horizontal-symbolic"
                onClicked: moreMenu.popup(moreButton, 0, moreButton.height + 4)
                Menu {
                    id: moreMenu
                    MenuItem { text: qsTr("New Folder") }
                    MenuItem { text: qsTr("Open in New Tab") }
                    MenuItem { text: qsTr("Rename…") }
                    MenuSeparator { }
                    MenuItem { text: qsTr("Show Hidden Files"); checkable: true; checked: true }
                    Menu {
                        title: qsTr("Sort By")
                        MenuItem { text: qsTr("Name"); checkable: true; checked: true }
                        MenuItem { text: qsTr("Size"); checkable: true }
                        MenuItem { text: qsTr("Date Modified"); checkable: true }
                    }
                    MenuSeparator { }
                    MenuItem { text: qsTr("Move to Trash…"); onTriggered: trashDialog.open() }
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Sidebar
        ColumnLayout {
            Layout.preferredWidth: 200
            Layout.fillWidth: false
            Layout.fillHeight: true
            Layout.topMargin: 4
            spacing: 0
            Label {
                text: qsTr("Favorites")
                font: Theme.smallEmphasized
                color: Theme.secondaryLabel
                Layout.leftMargin: 18
                Layout.bottomMargin: 4
            }
            Repeater {
                model: [
                    { text: qsTr("Recents"), icon: "document-open-recent" },
                    { text: qsTr("Applications"), icon: "applications-utilities" },
                    { text: qsTr("Desktop"), icon: "user-desktop" },
                    { text: qsTr("Documents"), icon: "folder-documents" },
                    { text: qsTr("Downloads"), icon: "folder-download" },
                    { text: qsTr("Pictures"), icon: "folder-pictures" }
                ]
                ItemDelegate {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    text: modelData.text
                    icon.name: modelData.icon
                    icon.color: highlighted ? Theme.accentText : Theme.accent
                    highlighted: sidebar.current === index
                    onClicked: sidebar.current = index
                }
            }
            QtObject { id: sidebar; property int current: 3 }
            Item { Layout.fillHeight: true }
        }

        Flickable {
            id: page
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: content.implicitHeight + 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { }

            ColumnLayout {
                id: content
                x: 12
                y: 4
                width: page.width - 32
                spacing: 16

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    Image {
                        anchors.fill: parent
                        source: window.image
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 1200
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: bannerMask
                        }
                    }
                    Rectangle {
                        id: bannerMask
                        anchors.fill: parent
                        radius: 18
                        visible: false
                        layer.enabled: true
                    }
                    // Scrim, so the title stays legible over light parts of the image.
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.38) }
                            GradientStop { position: 0.65; color: Qt.rgba(0, 0, 0, 0) }
                        }
                    }
                    Column {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: 20
                        Text { text: qsTr("Liquid Glass"); font: Typography.largeTitle; color: "white" }
                        Text { text: qsTr("Qt Quick Controls style"); font: Theme.body; color: Qt.rgba(1, 1, 1, 0.85) }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 16
                    rowSpacing: 16

                    GroupBox {
                        title: qsTr("Buttons")
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10
                            RowLayout {
                                spacing: 8
                                Button { text: qsTr("Cancel") }
                                Button { text: qsTr("Save"); highlighted: true }
                                Button { text: qsTr("Share"); flat: true }
                                Button { text: qsTr("Delete"); enabled: false }
                            }
                            RowLayout {
                                spacing: 8
                                RoundButton { icon.name: "list-add"; highlighted: true }
                                RoundButton { icon.name: "media-playback-start" }
                                ToolButton { icon.name: "format-text-bold"; checkable: true; checked: true }
                                ToolButton { icon.name: "format-text-italic"; checkable: true }
                                ToolButton { icon.name: "format-text-underline"; checkable: true }
                                Button { text: qsTr("Move to Trash…"); onClicked: trashDialog.open() }
                            }
                        }
                    }

                    GroupBox {
                        title: qsTr("Selection")
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        GridLayout {
                            anchors.fill: parent
                            columns: 2
                            rowSpacing: 2
                            columnSpacing: 20
                            CheckBox { text: qsTr("Show hidden files"); checked: true }
                            Switch { text: qsTr("Wi-Fi"); checked: true }
                            CheckBox { text: qsTr("Sort folders first"); tristate: true; checkState: Qt.PartiallyChecked }
                            Switch { text: qsTr("Bluetooth") }
                            RadioButton { text: qsTr("Light"); checked: !Theme.dark; onClicked: Theme.colorScheme = "light" }
                            RadioButton { text: qsTr("Dark"); checked: Theme.dark; onClicked: Theme.colorScheme = "dark" }
                        }
                    }

                    GroupBox {
                        title: qsTr("Values")
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        GridLayout {
                            anchors.fill: parent
                            columns: 3
                            columnSpacing: 10
                            Label { text: qsTr("Volume:") }
                            Slider { id: volume; Layout.fillWidth: true; value: 0.6 }
                            Label { text: Math.round(volume.value * 100) + " %"; font.features: { "tnum": 1 }; Layout.preferredWidth: 40 }
                            Label { text: qsTr("Brightness:") }
                            Slider { Layout.fillWidth: true; value: 0.3 }
                            Item { }
                            Label { text: qsTr("Copying:") }
                            ProgressBar { Layout.fillWidth: true; value: 0.62 }
                            Label { text: qsTr("62 %"); color: Theme.secondaryLabel }
                            Label { text: qsTr("Indexing:") }
                            ProgressBar { Layout.fillWidth: true; indeterminate: true }
                            Item { }
                        }
                    }

                    GroupBox {
                        title: qsTr("Text")
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        GridLayout {
                            anchors.fill: parent
                            columns: 2
                            columnSpacing: 10
                            Label { text: qsTr("Name:") }
                            TextField { Layout.fillWidth: true; text: qsTr("Holiday Photos") }
                            Label { text: qsTr("Tags:") }
                            TextField { Layout.fillWidth: true; placeholderText: qsTr("Add tags") }
                            Label { text: qsTr("Sort by:") }
                            ComboBox {
                                id: sortBox
                                Layout.fillWidth: true
                                model: [qsTr("Name"), qsTr("Kind"), qsTr("Date Modified"), qsTr("Size"), qsTr("Tags")]
                                currentIndex: 2
                            }
                        }
                    }
                }

                Frame {
                    Layout.fillWidth: true
                    padding: 6
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0
                        Repeater {
                            model: [qsTr("Beach.heic"), qsTr("Mountains.heic"), qsTr("City at Night.heic"), qsTr("Forest.heic")]
                            ItemDelegate {
                                required property string modelData
                                required property int index
                                Layout.fillWidth: true
                                text: modelData
                                icon.name: "image-x-generic"
                                highlighted: index === 1
                            }
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: trashDialog
        anchors.centerIn: parent
        width: 380
        modal: true
        title: qsTr("Move “Holiday Photos” to the Trash?")
        Label {
            width: parent.width
            wrapMode: Text.Wrap
            text: qsTr("The folder will be deleted when you empty the Trash.")
            color: Theme.secondaryLabel
        }
        footer: DialogButtonBox {
            Button { text: qsTr("Cancel"); DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button { text: qsTr("Move to Trash"); DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
        }
    }
}
