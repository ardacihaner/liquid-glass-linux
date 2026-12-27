import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

// Pop-up button with a glass list.
T.ComboBox {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 4
    leftPadding: padding + (!control.mirrored || !indicator || !indicator.visible ? 0 : indicator.width + spacing)
    rightPadding: padding + (control.mirrored || !indicator || !indicator.visible ? 0 : indicator.width + spacing)
    spacing: 6

    delegate: ItemDelegate {
        required property var model
        required property int index

        width: ListView.view.width
        leftPadding: 26
        text: model[control.textRole]
        font: control.font
        highlighted: control.highlightedIndex === index
        hoverEnabled: control.hoverEnabled

        Checkmark {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 9
            color: parent.highlighted ? Theme.accentText : Theme.label
            visible: control.currentIndex === parent.index
        }
    }

    indicator: Chevron {
        x: control.mirrored ? control.padding + 6 : control.width - width - control.padding - 8
        y: control.topPadding + (control.availableHeight - height) / 2
        direction: control.editable ? "down" : "updown"
        color: control.enabled ? Theme.label : Theme.tertiaryLabel
    }

    contentItem: T.TextField {
        leftPadding: !control.mirrored ? 10 : 2
        rightPadding: control.mirrored ? 10 : 2
        topPadding: 0
        bottomPadding: 0

        text: control.editable ? control.editText : control.displayText

        enabled: control.editable
        autoScroll: control.editable
        readOnly: control.down
        inputMethodHints: control.inputMethodHints
        validator: control.validator
        selectByMouse: control.selectTextByMouse

        font: control.font
        color: control.enabled ? Theme.label : Theme.tertiaryLabel
        selectionColor: Theme.selection
        selectedTextColor: Theme.label
        verticalAlignment: Text.AlignVCenter
    }

    background: Rectangle {
        implicitWidth: 140
        implicitHeight: Theme.controlHeight
        radius: control.editable ? Theme.fieldRadius : height / 2
        visible: !control.flat || control.down || control.hovered
        color: control.editable ? Theme.controlBackground
            : control.down ? Theme.fill
            : control.hovered ? Qt.tint(Theme.secondaryFill, Theme.quaternaryFill)
            : Theme.secondaryFill
        border.width: control.editable ? 1 : 0
        border.color: control.activeFocus ? Theme.accent : Theme.border
        FocusRing {
            visible: control.visualFocus || (control.editable && control.activeFocus)
            controlRadius: parent.radius
        }
    }

    popup: T.Popup {
        y: control.height + 4
        width: Math.max(control.width, contentItem.implicitWidth + leftPadding + rightPadding)
        height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding,
                         control.Window.height - topMargin - bottomMargin)
        topMargin: 8
        bottomMargin: 8
        padding: 5
        font: control.font

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 }
            NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.animation; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 100 }
        }

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            T.ScrollIndicator.vertical: ScrollIndicator { }
        }

        background: GlassPanel {
            radius: Theme.menuRadius
        }
    }
}
