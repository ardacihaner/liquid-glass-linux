import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Buttons")
    subtitle: qsTr("Push buttons, icon buttons and toggle buttons")

    property int clicks: 0

    CatalogSection {
        title: qsTr("Styles")

        FormRow {
            label: qsTr("Prominent:")
            Button { text: qsTr("Continue"); highlighted: true; onClicked: page.clicks++ }
        }
        FormRow {
            label: qsTr("Bordered:")
            Button { text: qsTr("Cancel"); onClicked: page.clicks++ }
        }
        FormRow {
            label: qsTr("Borderless:")
            Button { text: qsTr("Learn More"); flat: true; onClicked: page.clicks++ }
        }
        FormRow {
            label: qsTr("Destructive:")
            Button {
                id: deleteButton
                text: qsTr("Delete")
                onClicked: page.clicks++
                contentItem: Text {
                    text: deleteButton.text
                    font: deleteButton.font
                    color: Theme.red
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
        FormRow {
            label: qsTr("Disabled:")
            Button { text: qsTr("Continue"); highlighted: true; enabled: false }
            Button { text: qsTr("Cancel"); enabled: false }
        }
        FormRow {
            label: qsTr("Clicks:")
            Label { text: page.clicks; font: Typography.custom(13, Font.Normal, false, { "tnum": 1 }) }
        }
    }

    CatalogSection {
        title: qsTr("Sizes")

        FormRow {
            label: qsTr("Small:")
            Button { text: qsTr("Continue"); highlighted: true; font: Theme.small; implicitHeight: 22; leftPadding: 10; rightPadding: 10 }
            Button { text: qsTr("Cancel"); font: Theme.small; implicitHeight: 22; leftPadding: 10; rightPadding: 10 }
        }
        FormRow {
            label: qsTr("Regular:")
            Button { text: qsTr("Continue"); highlighted: true }
            Button { text: qsTr("Cancel") }
        }
        FormRow {
            label: qsTr("Large:")
            Button { text: qsTr("Continue"); highlighted: true; font: Typography.custom(15, Font.Medium); implicitHeight: 36; leftPadding: 20; rightPadding: 20 }
            Button { text: qsTr("Cancel"); font: Typography.custom(15); implicitHeight: 36; leftPadding: 20; rightPadding: 20 }
        }
    }

    CatalogSection {
        title: qsTr("Icons")

        FormRow {
            label: qsTr("Round:")
            RoundButton { icon.name: "list-add"; highlighted: true }
            RoundButton { icon.name: "media-playback-start" }
            RoundButton { icon.name: "love" }
            RoundButton { icon.name: "edit-delete"; enabled: false }
        }
        FormRow {
            label: qsTr("Icon and text:")
            Button { text: qsTr("Share"); icon.name: "emblem-shared-symbolic" }
            Button { text: qsTr("New Folder"); icon.name: "folder-new"; highlighted: true }
        }
        FormRow {
            label: qsTr("Toolbar:")
            ToolButton { icon.name: "go-previous" }
            ToolButton { icon.name: "go-next"; enabled: false }
            ToolSeparator { }
            ToolButton { icon.name: "view-list-icons" }
            ToolButton { icon.name: "view-list-details" }
            ToolButton { icon.name: "view-list-tree" }
        }
    }

    CatalogSection {
        title: qsTr("Toggle Buttons")

        FormRow {
            label: qsTr("Text style:")
            ToolButton { icon.name: "format-text-bold"; checkable: true; checked: true }
            ToolButton { icon.name: "format-text-italic"; checkable: true }
            ToolButton { icon.name: "format-text-underline"; checkable: true }
        }
        FormRow {
            label: qsTr("Push on/off:")
            Button { text: qsTr("Mute"); checkable: true }
        }
    }

    CatalogSection {
        title: qsTr("Button Boxes")

        FormRow {
            label: qsTr("Dialog:")
            DialogButtonBox {
                Layout.fillWidth: true
                Button { text: qsTr("Don’t Save"); DialogButtonBox.buttonRole: DialogButtonBox.DestructiveRole }
                Button { text: qsTr("Cancel"); DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
                Button { text: qsTr("Save"); DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
            }
        }
    }
}
