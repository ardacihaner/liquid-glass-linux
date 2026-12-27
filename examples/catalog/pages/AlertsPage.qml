import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Alerts and Sheets")
    subtitle: qsTr("Alerts, sheets, popovers and action sheets")

    property string result: ""

    Timer {
        running: page.openOnStart !== ""
        interval: 400
        onTriggered: {
            if (page.openOnStart === "alert")
                alert.open()
            else if (page.openOnStart === "sheet")
                sheet.open()
            else if (page.openOnStart === "popover")
                popover.open()
        }
    }

    CatalogSection {
        title: qsTr("Presentations")

        FormRow {
            label: qsTr("Alert:")
            Button { text: qsTr("Delete File…"); onClicked: alert.open() }
        }
        FormRow {
            label: qsTr("Sheet:")
            Button { text: qsTr("New Event…"); onClicked: sheet.open() }
        }
        FormRow {
            label: qsTr("Popover:")
            Button {
                id: popoverButton
                text: qsTr("Text Size")
                icon.name: "font"
                onClicked: popover.opened ? popover.close() : popover.open()

                Popup {
                    id: popover
                    x: (popoverButton.width - width) / 2
                    y: popoverButton.height + 8
                    width: 260
                    padding: 16

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10
                        Label { text: qsTr("Text Size"); font: Theme.emphasized }
                        RowLayout {
                            spacing: 8
                            Label { text: "A"; font: Typography.custom(11) }
                            Slider { id: textSize; from: 11; to: 21; stepSize: 1; snapMode: Slider.SnapAlways; value: 13; Layout.fillWidth: true }
                            Label { text: "A"; font: Typography.custom(19) }
                        }
                        Label {
                            text: qsTr("The quick brown fox")
                            font: Typography.custom(textSize.value)
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        CheckBox { text: qsTr("Use bold text") }
                    }
                }
            }
        }
        FormRow {
            label: qsTr("Action sheet:")
            Button {
                id: shareButton
                text: qsTr("Share…")
                icon.name: "emblem-shared-symbolic"
                onClicked: shareMenu.popup(shareButton, 0, shareButton.height + 4)
                Menu {
                    id: shareMenu
                    MenuItem { text: qsTr("Mail"); icon.name: "mail-send"; onTriggered: page.result = text }
                    MenuItem { text: qsTr("Messages"); icon.name: "dialog-messages"; onTriggered: page.result = text }
                    MenuItem { text: qsTr("AirDrop"); icon.name: "network-wireless"; onTriggered: page.result = text }
                    MenuSeparator { }
                    MenuItem { text: qsTr("Copy Link"); icon.name: "edit-copy"; onTriggered: page.result = text }
                }
            }
        }
        FormRow {
            label: qsTr("Result:")
            Label {
                text: page.result || qsTr("None")
                color: page.result ? Theme.label : Theme.secondaryLabel
            }
        }
    }

    // macOS alert: icon, bold title, message, buttons side by side
    Dialog {
        id: alert
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 300
        modal: true
        padding: 20
        topPadding: 24

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 10
            IconImage {
                Layout.alignment: Qt.AlignHCenter
                name: "dialog-warning"
                sourceSize: Qt.size(56, 56)
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: qsTr("Delete “Report.pdf”?")
                font: Theme.emphasized
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: qsTr("This item will be deleted immediately. You can’t undo this action.")
                font: Theme.small
                color: Theme.secondaryLabel
            }
        }

        footer: DialogButtonBox {
            Button { text: qsTr("Cancel"); DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button { text: qsTr("Delete"); DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
        }
        onAccepted: page.result = qsTr("Deleted")
        onRejected: page.result = qsTr("Cancelled")
    }

    // Sheet: attached to the top of the window
    Dialog {
        id: sheet
        parent: Overlay.overlay
        x: (parent.width - width) / 2
        y: 64
        width: 460
        modal: true
        title: qsTr("New Event")

        GridLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            columns: 2
            columnSpacing: 12
            rowSpacing: 10
            Label { text: qsTr("Title:"); Layout.alignment: Qt.AlignRight }
            TextField { id: eventTitle; placeholderText: qsTr("New Event"); Layout.fillWidth: true }
            Label { text: qsTr("Starts:"); Layout.alignment: Qt.AlignRight }
            ComboBox { model: [qsTr("Today at 10:00"), qsTr("Today at 14:00"), qsTr("Tomorrow at 09:00")]; Layout.fillWidth: true }
            Label { text: qsTr("Calendar:"); Layout.alignment: Qt.AlignRight }
            ComboBox { model: [qsTr("Home"), qsTr("Work"), qsTr("Family")]; Layout.fillWidth: true }
            Label { text: qsTr("Alert:"); Layout.alignment: Qt.AlignRight }
            Switch { checked: true }
            Label { text: qsTr("Notes:"); Layout.alignment: Qt.AlignRight | Qt.AlignTop; Layout.topMargin: 6 }
            TextArea { placeholderText: qsTr("Add notes"); Layout.fillWidth: true; Layout.preferredHeight: 70; wrapMode: TextEdit.Wrap }
        }

        footer: DialogButtonBox {
            Button { text: qsTr("Cancel"); DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button { text: qsTr("Add"); DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
        }
        onAccepted: page.result = qsTr("Added “%1”").arg(eventTitle.text || qsTr("New Event"))
        onRejected: page.result = qsTr("Cancelled")
    }
}
