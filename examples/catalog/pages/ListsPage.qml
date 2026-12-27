import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Lists")
    subtitle: qsTr("Grouped lists, selectable lists and tables")

    // A grouped-list row: tile, title, then a value, a switch or a chevron.
    component SettingRow: FormRow {
        id: settingRow
        property string iconName
        property color tint
        property string value
        property bool toggle: false
        property bool toggled: false
        trailing: true
        labelWidth: 220

        leading: IconTile {
            iconName: settingRow.iconName
            tint: settingRow.tint
        }
        Label { visible: settingRow.value !== ""; text: settingRow.value; color: Theme.secondaryLabel }
        Switch { visible: settingRow.toggle; checked: settingRow.toggled }
        IconImage {
            visible: !settingRow.toggle
            name: "go-next"
            sourceSize: Qt.size(12, 12)
            color: Theme.tertiaryLabel
        }
    }

    CatalogSection {
        title: qsTr("Grouped")

        SettingRow { label: qsTr("Wi-Fi"); iconName: "network-wireless"; tint: "#007aff"; value: qsTr("Home") }
        SettingRow { label: qsTr("Bluetooth"); iconName: "network-bluetooth"; tint: "#007aff"; value: qsTr("On") }
        SettingRow { label: qsTr("Network"); iconName: "preferences-system-network-symbolic"; tint: "#007aff" }
        SettingRow { label: qsTr("Notifications"); iconName: "preferences-desktop-notification"; tint: "#ff3b30" }
        SettingRow { label: qsTr("Sound"); iconName: "audio-volume-high-symbolic"; tint: "#ff2d55" }
        SettingRow { label: qsTr("Focus"); iconName: "im-user"; tint: "#5856d6"; toggle: true; toggled: true }
        SettingRow { label: qsTr("Screen Time"); iconName: "chronometer"; tint: "#5856d6"; toggle: true }
    }

    CatalogSection {
        title: qsTr("Selectable")

        FormRow {
            wide: true
            ListView {
                id: files
                Layout.fillWidth: true
                Layout.preferredHeight: contentHeight
                Layout.topMargin: 5
                Layout.bottomMargin: 5
                interactive: false
                currentIndex: 1
                keyNavigationEnabled: true
                focus: true
                model: [
                    { name: qsTr("Beach.heic"), icon: "image-x-generic" },
                    { name: qsTr("Notes.txt"), icon: "text-plain" },
                    { name: qsTr("Podcast.m4a"), icon: "audio-x-generic" },
                    { name: qsTr("Trailer.mov"), icon: "video-x-generic" },
                    { name: qsTr("Report.pdf"), icon: "application-pdf" }
                ]
                delegate: ItemDelegate {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    text: modelData.name
                    icon.name: modelData.icon
                    icon.color: "transparent"
                    highlighted: ListView.isCurrentItem
                    onClicked: { ListView.view.currentIndex = index; ListView.view.forceActiveFocus() }
                }
            }
        }
    }

    CatalogSection {
        title: qsTr("Table")

        FormRow {
            wide: true
            ColumnLayout {
                id: table
                property int selected: 2
                readonly property var widths: [0.44, 0.24, 0.14, 0.18]
                spacing: 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 6

                // Header
                Row {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    Repeater {
                        model: [qsTr("Name"), qsTr("Date Modified"), qsTr("Size"), qsTr("Kind")]
                        Label {
                            required property string modelData
                            required property int index
                            width: table.width * table.widths[index]
                            height: 28
                            leftPadding: 10
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            font: Theme.smallEmphasized
                            color: Theme.secondaryLabel
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.separator }

                Repeater {
                    model: [
                        [qsTr("Applications"), qsTr("Today at 09:41"), "--", qsTr("Folder")],
                        [qsTr("Beach.heic"), qsTr("Yesterday at 18:20"), "4.2 MB", qsTr("HEIF Image")],
                        [qsTr("Notes.txt"), qsTr("12 June 2026"), "2 KB", qsTr("Plain Text")],
                        [qsTr("Podcast.m4a"), qsTr("3 May 2026"), "48.1 MB", qsTr("Audio")],
                        [qsTr("Report.pdf"), qsTr("1 April 2026"), "820 KB", qsTr("PDF Document")]
                    ]
                    Rectangle {
                        id: tableRow
                        required property var modelData
                        required property int index
                        readonly property bool selected: table.selected === index
                        Layout.fillWidth: true
                        implicitHeight: 26
                        radius: 6
                        color: selected ? Theme.accent : index % 2 ? Theme.quaternaryFill : "transparent"
                        Row {
                            anchors.fill: parent
                            Repeater {
                                model: tableRow.modelData
                                Label {
                                    required property string modelData
                                    required property int index
                                    width: table.width * table.widths[index]
                                    height: tableRow.height
                                    leftPadding: 10
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    text: modelData
                                    font: Typography.custom(13, Font.Normal, false, { "tnum": 1 })
                                    color: tableRow.selected ? Theme.accentText : index === 0 ? Theme.label : Theme.secondaryLabel
                                }
                            }
                        }
                        TapHandler { onTapped: table.selected = tableRow.index }
                    }
                }
            }
        }
    }
}
