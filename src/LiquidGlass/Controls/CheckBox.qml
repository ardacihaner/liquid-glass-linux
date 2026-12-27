import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.CheckBox {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 4
    spacing: 7

    readonly property bool _on: control.checkState !== Qt.Unchecked

    indicator: Rectangle {
        implicitWidth: 16
        implicitHeight: 16
        x: control.text ? (control.mirrored ? control.width - width - control.rightPadding : control.leftPadding)
                        : control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2
        radius: 4.5
        opacity: control.enabled ? 1 : 0.5
        color: control._on ? (control.down ? Theme.accentPressed : Theme.accent)
            : control.down ? Theme.fill : Theme.controlBackground
        border.width: control._on ? 0 : 1
        border.color: Theme.border
        Behavior on color { ColorAnimation { duration: 90 } }

        Checkmark {
            anchors.centerIn: parent
            width: 10
            height: 9
            visible: control.checkState === Qt.Checked
        }
        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 2
            radius: 1
            color: Theme.accentText
            visible: control.checkState === Qt.PartiallyChecked
        }
        FocusRing {
            visible: control.visualFocus
            controlRadius: parent.radius
        }
    }

    contentItem: CheckLabel {
        leftPadding: control.indicator && !control.mirrored ? control.indicator.width + control.spacing : 0
        rightPadding: control.indicator && control.mirrored ? control.indicator.width + control.spacing : 0
        text: control.text
        font: control.font
        color: control.enabled ? Theme.label : Theme.tertiaryLabel
    }
}
