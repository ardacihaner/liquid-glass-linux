import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl
import QtQuick.Effects
import LiquidGlass

// While pressed, the knob stretches and turns into clear glass over the track.
T.Switch {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             implicitIndicatorHeight + topPadding + bottomPadding)

    padding: 4
    spacing: 8

    indicator: Item {
        id: indicator
        implicitWidth: 40
        implicitHeight: 24
        x: control.text ? (control.mirrored ? control.width - width - control.rightPadding : control.leftPadding)
                        : control.leftPadding + (control.availableWidth - width) / 2
        y: control.topPadding + (control.availableHeight - height) / 2
        opacity: control.enabled ? 1 : 0.5

        Rectangle {
            id: track
            anchors.fill: parent
            radius: height / 2
            color: control.checked ? Theme.accent : Theme.fill
            Behavior on color { ColorAnimation { duration: Theme.animation } }
        }

        Item {
            id: knob
            readonly property real restWidth: 20
            width: control.pressed ? 30 : restWidth
            height: control.pressed ? 28 : 20
            x: 2 + control.visualPosition * (indicator.width - restWidth - 4) - (width - restWidth) * control.visualPosition
            y: (indicator.height - height) / 2
            Behavior on width { NumberAnimation { duration: Theme.animation; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: Theme.animation; easing.type: Easing.OutBack } }
            Behavior on x {
                enabled: !control.pressed
                NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic }
            }

            LiquidGlass {
                anchors.fill: parent
                visible: solid.opacity < 0.999
                source: track
                material: Theme.knobMaterial
                adaptiveContent: false
            }

            Rectangle {
                id: solid
                anchors.fill: parent
                radius: height / 2
                color: Theme.dark ? "#f2f2f7" : "#ffffff"
                opacity: control.pressed ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animation } }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.3)
                    shadowBlur: 0.25
                    shadowVerticalOffset: 1
                }
            }
        }

        FocusRing {
            visible: control.visualFocus
            controlRadius: track.radius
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
