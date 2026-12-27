import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.TabButton {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 3
    horizontalPadding: 14
    spacing: 6
    icon.width: 16
    icon.height: 16
    icon.color: control.enabled ? Theme.label : Theme.tertiaryLabel

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        icon: control.icon
        text: control.text
        font: control.checked ? Theme.emphasized : control.font
        color: control.enabled ? Theme.label : Theme.tertiaryLabel
    }

    background: Rectangle {
        implicitHeight: Theme.controlHeight - 4
        radius: height / 2
        color: !control.checked && control.down ? Theme.tertiaryFill
            : !control.checked && control.hovered ? Theme.quaternaryFill : "transparent"
    }
}
