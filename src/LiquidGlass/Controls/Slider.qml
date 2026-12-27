import QtQuick
import QtQuick.Templates as T
import QtQuick.Effects
import LiquidGlass

// While dragged, the knob grows into a clear glass lens over the track.
T.Slider {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitHandleWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitHandleHeight + topPadding + bottomPadding)

    padding: 4

    // The track, with room around it for the lens to show.
    background: Item {
        x: control.leftPadding
        y: control.topPadding
        implicitWidth: control.horizontal ? 200 : 24
        implicitHeight: control.horizontal ? 24 : 200
        width: control.availableWidth
        height: control.availableHeight
        opacity: control.enabled ? 1 : 0.5

        Rectangle {
            id: track
            x: control.horizontal ? 0 : (parent.width - width) / 2
            y: control.horizontal ? (parent.height - height) / 2 : 0
            width: control.horizontal ? parent.width : 5
            height: control.horizontal ? 5 : parent.height
            radius: 2.5
            color: Theme.fill
            scale: control.horizontal && control.mirrored ? -1 : 1

            Rectangle {
                y: control.horizontal ? 0 : control.visualPosition * parent.height
                width: control.horizontal ? control.position * parent.width : parent.width
                height: control.horizontal ? parent.height : control.position * parent.height
                radius: 2.5
                color: Theme.accent
            }
        }
    }

    handle: Item {
        id: knob
        readonly property real restLength: 26
        readonly property real restThickness: 18
        property real grow: control.pressed ? 1.55 : 1
        implicitWidth: control.horizontal ? restLength : restThickness
        implicitHeight: control.horizontal ? restThickness : restLength
        width: implicitWidth * grow
        height: implicitHeight * grow
        x: control.leftPadding + (control.horizontal
            ? control.visualPosition * (control.availableWidth - implicitWidth) - (width - implicitWidth) / 2
            : (control.availableWidth - width) / 2)
        y: control.topPadding + (control.horizontal
            ? (control.availableHeight - height) / 2
            : control.visualPosition * (control.availableHeight - implicitHeight) - (height - implicitHeight) / 2)
        Behavior on grow { NumberAnimation { duration: Theme.animation; easing.type: Easing.OutBack } }

        LiquidGlass {
            anchors.fill: parent
            visible: solid.opacity < 0.999
            source: control.background
            material: Theme.knobMaterial
            adaptiveContent: false
        }

        Rectangle {
            id: solid
            anchors.fill: parent
            radius: Math.min(width, height) / 2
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

        FocusRing {
            visible: control.visualFocus
            controlRadius: solid.radius
        }
    }
}
