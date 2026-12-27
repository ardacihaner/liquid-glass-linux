import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Menus")
    subtitle: qsTr("Pull-down menus, context menus and tool tips")

    property string lastAction: ""

    Timer {
        running: page.openOnStart === "menu"
        interval: 400
        onTriggered: actionsMenu.popup(actionsButton, 0, actionsButton.height + 4)
    }

    component ActionItem: MenuItem {
        onTriggered: page.lastAction = text.replace("…", "")
    }

    CatalogSection {
        title: qsTr("Menus")

        FormRow {
            label: qsTr("Pull-down:")
            Button {
                id: actionsButton
                text: qsTr("Actions")
                icon.name: "go-down"
                LayoutMirroring.enabled: true
                onClicked: actionsMenu.popup(actionsButton, 0, actionsButton.height + 4)

                Menu {
                    id: actionsMenu
                    ActionItem { text: qsTr("New Folder"); icon.name: "folder-new" }
                    ActionItem { text: qsTr("Duplicate"); icon.name: "edit-copy" }
                    ActionItem { text: qsTr("Rename…"); icon.name: "edit-rename" }
                    MenuSeparator { }
                    ActionItem { text: qsTr("Show Preview"); checkable: true; checked: true }
                    Menu {
                        title: qsTr("Sort By")
                        ActionItem { text: qsTr("Name"); checkable: true; checked: true }
                        ActionItem { text: qsTr("Date Modified"); checkable: true }
                        ActionItem { text: qsTr("Size"); checkable: true }
                    }
                    MenuSeparator { }
                    ActionItem { text: qsTr("Move to Trash"); icon.name: "user-trash" }
                    ActionItem { text: qsTr("Get Info"); enabled: false }
                }
            }
        }
        FormRow {
            label: qsTr("Pop-up:")
            ComboBox {
                model: [qsTr("Automatic"), qsTr("Light"), qsTr("Dark")]
                Layout.preferredWidth: 180
            }
        }
        FormRow {
            label: qsTr("Context menu:")
            detail: qsTr("Right-click the file")
            Rectangle {
                id: fileTile
                implicitWidth: 104
                implicitHeight: 92
                radius: 10
                color: contextMenu.visible ? Theme.selection : "transparent"
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: "application-pdf"
                        sourceSize: Qt.size(48, 48)
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qsTr("Report.pdf")
                        font: Theme.small
                    }
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: (point) => contextMenu.popup(fileTile, point.position.x, point.position.y)
                }
                TapHandler {
                    acceptedDevices: PointerDevice.TouchScreen
                    onLongPressed: contextMenu.popup(fileTile, fileTile.width / 2, fileTile.height / 2)
                }
                Menu {
                    id: contextMenu
                    ActionItem { text: qsTr("Open") }
                    ActionItem { text: qsTr("Open With…") }
                    MenuSeparator { }
                    ActionItem { text: qsTr("Get Info") }
                    ActionItem { text: qsTr("Rename…") }
                    ActionItem { text: qsTr("Compress “Report.pdf”") }
                    ActionItem { text: qsTr("Duplicate") }
                    MenuSeparator { }
                    ActionItem { text: qsTr("Copy") }
                    ActionItem { text: qsTr("Share…") }
                    MenuSeparator { }
                    ActionItem { text: qsTr("Move to Trash") }
                }
            }
        }
        FormRow {
            label: qsTr("Last action:")
            Label {
                text: page.lastAction || qsTr("None")
                color: page.lastAction ? Theme.label : Theme.secondaryLabel
            }
        }
    }

    CatalogSection {
        title: qsTr("Tool Tips")

        FormRow {
            label: qsTr("On hover:")
            ToolButton {
                icon.name: "emblem-shared-symbolic"
                ToolTip.text: qsTr("Share")
                ToolTip.visible: hovered
                ToolTip.delay: 500
            }
            ToolButton {
                icon.name: "starred-symbolic"
                ToolTip.text: qsTr("Add to Favorites")
                ToolTip.visible: hovered
                ToolTip.delay: 500
            }
        }
        FormRow {
            label: qsTr("Always shown:")
            Button {
                id: tipButton
                text: qsTr("Show Tool Tip")
                checkable: true
                ToolTip.text: qsTr("Ctrl+S")
                ToolTip.visible: checked
            }
        }
    }
}
