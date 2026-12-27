import QtQuick
import QtQuick.Templates as T

// Borderless, on the window background, as in macOS 26.
T.ToolBar {
    id: control
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding)
    padding: 8
    horizontalPadding: 12
    background: Rectangle {
        implicitHeight: 48
        color: Theme.windowBackground
    }
}
