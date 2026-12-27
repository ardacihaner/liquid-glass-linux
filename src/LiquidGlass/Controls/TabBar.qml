import QtQuick
import QtQuick.Templates as T

// Segmented control: the selected segment slides between tabs.
T.TabBar {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 2
    spacing: 0

    contentItem: ListView {
        model: control.contentModel
        currentIndex: control.currentIndex
        spacing: control.spacing
        orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.AutoFlickIfNeeded
        snapMode: ListView.SnapToItem
        highlightMoveDuration: 220
        highlightMoveVelocity: -1
        highlightResizeDuration: 220
        highlightResizeVelocity: -1
        highlightFollowsCurrentItem: true
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: 40
        preferredHighlightEnd: width - 40
        highlight: Rectangle {
            radius: height / 2
            color: Theme.raised
            border.width: Theme.dark ? 0 : 0.5
            border.color: Qt.rgba(0, 0, 0, 0.06)
            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: -1
                z: -1
                radius: parent.radius
                color: Qt.rgba(0, 0, 0, Theme.dark ? 0.3 : 0.08)
            }
        }
    }

    background: Rectangle {
        implicitHeight: Theme.controlHeight
        radius: height / 2
        color: Theme.tertiaryFill
    }
}
