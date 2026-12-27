import QtQuick
import QtQuick.Controls.impl
import LiquidGlass.Controls

// A white symbol on a rounded colour tile, as in System Settings.
Rectangle {
    id: tile
    property alias iconName: icon.name
    property color tint: Theme.accent

    implicitWidth: 24
    implicitHeight: 24
    radius: 6
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(tile.tint, 1.18) }
        GradientStop { position: 1; color: tile.tint }
    }

    IconImage {
        id: icon
        anchors.centerIn: parent
        sourceSize: Qt.size(15, 15)
        color: "white"
    }
}
