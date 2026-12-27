import QtQuick
import QtQuick.Templates as T

T.Frame {
    id: control
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding)
    padding: 14
    background: Rectangle {
        radius: 12
        color: Theme.groupBackground
        border.width: 1
        border.color: Theme.separator
    }
}
