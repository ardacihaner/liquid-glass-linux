import QtQuick

// macOS keyboard focus ring around a control's background.
Rectangle {
    property real controlRadius: 0
    anchors.fill: parent
    anchors.margins: -3.5
    radius: controlRadius + 3.5
    color: "transparent"
    border.width: 3.5
    border.color: Theme.focusRing
}
