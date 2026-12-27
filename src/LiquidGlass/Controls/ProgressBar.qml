import QtQuick
import QtQuick.Templates as T

T.ProgressBar {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    contentItem: Item {
        implicitWidth: 200
        implicitHeight: 6
        clip: true

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: height / 2
            color: Theme.accent
            visible: !control.indeterminate
        }

        Rectangle {
            id: runner
            width: parent.width * 0.3
            height: parent.height
            radius: height / 2
            color: Theme.accent
            visible: control.indeterminate
            NumberAnimation on x {
                running: control.indeterminate && control.visible
                from: -runner.width
                to: control.width
                duration: 1200
                loops: Animation.Infinite
                easing.type: Easing.InOutQuad
            }
        }
    }

    background: Rectangle {
        implicitWidth: 200
        implicitHeight: 6
        y: (control.height - height) / 2
        height: 6
        radius: 3
        color: Theme.fill
    }
}
