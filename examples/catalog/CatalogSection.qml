import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass.Controls

// A titled group of FormRow items on a rounded card, as in System Settings.
ColumnLayout {
    id: section

    property string title
    property string footer
    default property alias rows: rowsColumn.data

    Layout.fillWidth: true
    spacing: 7

    Label {
        visible: text !== ""
        text: section.title
        font: Theme.emphasized
        Layout.leftMargin: 2
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: rowsColumn.implicitHeight
        radius: 12
        color: Theme.groupBackground
        border.width: 1
        border.color: Theme.separator

        Column {
            id: rowsColumn
            width: parent.width
        }
    }

    Label {
        visible: text !== ""
        text: section.footer
        font: Theme.small
        color: Theme.secondaryLabel
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        Layout.leftMargin: 2
    }
}
