import QtQuick
import QtQuick.Templates as T

// Overlay scroll bar: thin, widens under the pointer, fades when idle.
T.ScrollBar {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 3
    visible: control.policy !== T.ScrollBar.AlwaysOff
    minimumSize: orientation === Qt.Horizontal ? height / width : width / height

    contentItem: Rectangle {
        readonly property real thickness: control.interactive && (control.hovered || control.pressed) ? 9 : 6
        implicitWidth: thickness
        implicitHeight: thickness
        Behavior on implicitWidth { NumberAnimation { duration: 120 } }
        Behavior on implicitHeight { NumberAnimation { duration: 120 } }
        radius: Math.min(width, height) / 2
        color: Theme.dark ? Qt.rgba(1, 1, 1, control.pressed ? 0.6 : 0.42) : Qt.rgba(0, 0, 0, control.pressed ? 0.55 : 0.38)
        opacity: 0

        states: State {
            name: "active"
            when: control.policy === T.ScrollBar.AlwaysOn || (control.active && control.size < 1.0)
            PropertyChanges { control.contentItem.opacity: 1 }
        }
        transitions: Transition {
            from: "active"
            SequentialAnimation {
                PauseAnimation { duration: 700 }
                NumberAnimation { target: control.contentItem; duration: 250; property: "opacity"; to: 0 }
            }
        }
    }
}
