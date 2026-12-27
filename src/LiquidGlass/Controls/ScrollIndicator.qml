import QtQuick
import QtQuick.Templates as T

T.ScrollIndicator {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    padding: 3

    contentItem: Rectangle {
        implicitWidth: 5
        implicitHeight: 5
        radius: Math.min(width, height) / 2
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.42) : Qt.rgba(0, 0, 0, 0.38)
        visible: control.size < 1.0
        opacity: 0

        states: State {
            name: "active"
            when: control.active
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
