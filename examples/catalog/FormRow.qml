import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass.Controls

// One row of a CatalogSection: a label column and the controls, with a
// hairline to the row above.
Item {
    id: row

    property string label
    property string detail
    // Controls span the whole row, without the label column.
    property bool wide: label === ""
    // Controls sit at the trailing edge (switches, values).
    property bool trailing: false
    property real labelWidth: 150
    // An item before the label, such as an IconTile
    property alias leading: leadingLoader.sourceComponent
    default property alias content: controls.data

    width: parent ? parent.width : 0
    implicitHeight: Math.max(44, Math.max(labels.implicitHeight, controls.implicitHeight) + 18)

    Rectangle {
        visible: row.Positioner.index > 0
        x: 14
        width: row.width - 28
        height: 1
        color: Theme.separator
    }

    Loader {
        id: leadingLoader
        x: 14
        anchors.verticalCenter: parent.verticalCenter
    }

    ColumnLayout {
        id: labels
        visible: !row.wide
        x: 14 + (leadingLoader.item ? leadingLoader.width + 10 : 0)
        width: row.labelWidth
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label {
            text: row.label
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Label {
            visible: text !== ""
            text: row.detail
            font: Theme.small
            color: Theme.secondaryLabel
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }

    // True when a control fills the width (sliders, fields); otherwise the
    // controls keep their size, at the leading or the trailing edge.
    readonly property bool fills: {
        for (let i = 0; i < controls.children.length; ++i) {
            const c = controls.children[i]
            if (c.visible && c.Layout.fillWidth)
                return true
        }
        return false
    }

    Item {
        id: area
        anchors.left: row.wide ? row.left : labels.right
        anchors.leftMargin: row.wide ? 14 : 12
        anchors.right: row.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        height: controls.implicitHeight

        RowLayout {
            id: controls
            x: row.fills || !row.trailing ? 0 : area.width - width
            width: row.fills ? area.width : implicitWidth
            height: area.height
            spacing: 8
        }
    }
}
