import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.MenuItem {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 3
    leftPadding: 24
    rightPadding: 12
    spacing: 6
    icon.width: 16
    icon.height: 16

    readonly property color _textColor: !control.enabled ? Theme.tertiaryLabel
        : control.highlighted ? Theme.accentText : Theme.label

    contentItem: MenuItemIconLabel {
        readonly property real arrowPadding: control.subMenu && control.arrow ? control.arrow.width + control.spacing : 0
        leftPadding: control.mirrored ? arrowPadding : 0
        rightPadding: !control.mirrored ? arrowPadding : 0
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        alignment: Qt.AlignLeft
        icon: control.icon
        defaultIconColor: control._textColor
        text: control.text
        font: control.font
        color: control._textColor
        menuItem: control
    }

    indicator: Checkmark {
        x: control.mirrored ? control.width - width - 9 : 9
        y: (control.height - height) / 2
        width: 10
        height: 9
        visible: control.checked
        color: control._textColor
    }

    arrow: Chevron {
        x: control.mirrored ? 10 : control.width - width - 10
        y: (control.height - height) / 2
        visible: control.subMenu
        color: control._textColor
        rotation: control.mirrored ? 180 : 0
    }

    background: Rectangle {
        implicitWidth: 190
        implicitHeight: 26
        radius: Theme.smallRadius + 1
        color: control.highlighted ? (control.down ? Theme.accentPressed : Theme.accent) : "transparent"
    }
}
