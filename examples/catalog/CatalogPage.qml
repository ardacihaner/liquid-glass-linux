import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls

// A scrolling catalog page. Its content scrolls under the glass toolbar and
// starts right of the glass sidebar (`leading`). The optional `stage` spans
// the full width, under the sidebar too, for glass over photos.
Flickable {
    id: page

    property string title
    property string subtitle
    // Set by the window
    property real leading: 0
    property url image
    property string openOnStart

    property real stageHeight: 0
    property alias stage: stageItem.data
    default property alias content: column.data

    readonly property real margin: 28
    // Left edge and width of the content column
    readonly property real inset: leading + margin
    readonly property real columnWidth: Math.max(320, Math.min(width - inset - margin, 880))

    contentWidth: width
    contentHeight: frame.y + frame.implicitHeight + 48
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { }

    Column {
        id: frame
        y: 70
        width: page.width
        spacing: 26

        ColumnLayout {
            x: page.inset
            width: page.columnWidth
            spacing: 2
            Label {
                text: page.title
                font: Typography.custom(26, Font.Bold)
                color: Theme.label
            }
            Label {
                visible: text !== ""
                text: page.subtitle
                color: Theme.secondaryLabel
            }
        }

        Item {
            id: stageItem
            visible: page.stageHeight > 0
            width: page.width
            height: page.stageHeight
        }

        ColumnLayout {
            id: column
            x: page.inset
            width: page.columnWidth
            spacing: 26
        }
    }
}
