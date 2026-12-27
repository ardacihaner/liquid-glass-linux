import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

// List row: a rounded selection, accent when highlighted.
T.ItemDelegate {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 4
    horizontalPadding: 14
    leftInset: 5
    rightInset: 5
    spacing: 8
    icon.width: 16
    icon.height: 16
    icon.color: !control.enabled ? Theme.tertiaryLabel : control.highlighted ? Theme.accentText : Theme.label

    contentItem: IconLabel {
        spacing: control.spacing
        mirrored: control.mirrored
        display: control.display
        alignment: control.display === IconLabel.IconOnly || control.display === IconLabel.TextUnderIcon ? Qt.AlignCenter : Qt.AlignLeft
        icon: control.icon
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.tertiaryLabel
            : control.highlighted ? Theme.accentText : Theme.label
    }

    background: Rectangle {
        implicitWidth: 120
        implicitHeight: 28
        radius: Theme.smallRadius
        color: control.highlighted ? Theme.accent
            : control.down ? Theme.tertiaryFill
            : control.checked ? Theme.secondaryFill
            : control.hovered ? Theme.quaternaryFill : "transparent"
    }
}
