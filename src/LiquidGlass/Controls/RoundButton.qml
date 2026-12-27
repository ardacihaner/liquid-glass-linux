import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.RoundButton {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 6
    spacing: 6
    icon.width: 16
    icon.height: 16
    icon.color: !control.enabled ? Theme.tertiaryLabel : control._prominent ? Theme.accentText : Theme.label

    readonly property bool _prominent: (control.highlighted || control.checked) && !control.flat

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        icon: control.icon
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.tertiaryLabel : control._prominent ? Theme.accentText : Theme.label
    }

    background: Rectangle {
        implicitWidth: Theme.controlHeight
        implicitHeight: Theme.controlHeight
        radius: control.radius
        color: control._prominent ? (control.down ? Theme.accentPressed : Theme.accent)
            : control.flat ? (control.down ? Theme.tertiaryFill : control.hovered ? Theme.quaternaryFill : "transparent")
            : control.down ? Theme.fill : Theme.secondaryFill
        FocusRing {
            visible: control.visualFocus
            controlRadius: parent.radius
        }
    }
}
