import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

// Capsule push button. `highlighted` makes it the prominent (accent) button.
T.Button {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 5
    horizontalPadding: 14
    spacing: 6
    icon.width: 16
    icon.height: 16
    // The accept button of a dialog is the prominent one. The role enum isn't
    // reachable through QtQuick.Templates: AcceptRole is 0, YesRole 5.
    // (DialogButtonBox resets `highlighted`, so this is separate.)
    readonly property int _dialogRole: T.DialogButtonBox.buttonRole
    readonly property bool _default: _dialogRole === 0 || _dialogRole === 5
    icon.color: control._textColor

    readonly property bool _prominent: (control.highlighted || control.checked || control._default) && !control.flat
    readonly property color _textColor: !control.enabled ? Theme.tertiaryLabel
        : _prominent ? Theme.accentText
        : control.flat && control.highlighted ? Theme.accent
        : Theme.label

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        icon: control.icon
        color: control._textColor
        text: control.text
        font: control._prominent ? Theme.emphasized : control.font
    }

    background: Rectangle {
        implicitWidth: 72
        implicitHeight: Theme.controlHeight
        radius: height / 2
        opacity: control.enabled ? 1 : 0.6
        color: control._prominent ? (control.down ? Theme.accentPressed : Theme.accent)
            : control.flat ? (control.down ? Theme.tertiaryFill : control.hovered ? Theme.quaternaryFill : "transparent")
            : control.down ? Theme.fill
            : control.hovered ? Qt.tint(Theme.secondaryFill, Theme.quaternaryFill)
            : Theme.secondaryFill
        Behavior on color { ColorAnimation { duration: 90 } }

        FocusRing {
            visible: control.visualFocus
            controlRadius: parent.radius
        }
    }
}
