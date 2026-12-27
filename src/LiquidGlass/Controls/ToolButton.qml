import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ToolButton {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 6
    horizontalPadding: control.display === T.AbstractButton.IconOnly ? 6 : 10
    spacing: 6
    icon.width: 16
    icon.height: 16
    icon.color: !control.enabled ? Theme.tertiaryLabel : control.highlighted ? Theme.accent : Theme.label

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        icon: control.icon
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.tertiaryLabel
            : control.highlighted ? Theme.accent : Theme.label
    }

    background: Rectangle {
        implicitWidth: Theme.controlHeight
        implicitHeight: Theme.controlHeight
        radius: height / 2
        color: control.down ? Theme.fill
            : control.checked ? Theme.secondaryFill
            : control.hovered ? Theme.quaternaryFill : "transparent"
        Behavior on color { ColorAnimation { duration: 90 } }
        FocusRing {
            visible: control.visualFocus
            controlRadius: parent.radius
        }
    }
}
