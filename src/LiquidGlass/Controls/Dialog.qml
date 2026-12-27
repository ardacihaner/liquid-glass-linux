import QtQuick
import QtQuick.Templates as T

T.Dialog {
    id: control

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            contentWidth + leftPadding + rightPadding,
                            implicitHeaderWidth,
                            implicitFooterWidth)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding
                             + (implicitHeaderHeight > 0 ? implicitHeaderHeight + spacing : 0)
                             + (implicitFooterHeight > 0 ? implicitFooterHeight + spacing : 0))

    padding: 22
    topPadding: 10
    bottomPadding: 6

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 }
        NumberAnimation { property: "scale"; from: 0.92; to: 1; duration: 220; easing.type: Easing.OutBack }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 120 }
        NumberAnimation { property: "scale"; to: 0.96; duration: 120 }
    }

    background: GlassPanel {
        radius: Theme.dialogRadius
        material: Theme.dialogMaterial
    }

    header: Text {
        text: control.title
        visible: control.title
        elide: Text.ElideRight
        font: Theme.headline
        color: Theme.label
        leftPadding: 22
        rightPadding: 22
        topPadding: 22
    }

    footer: DialogButtonBox {
        visible: count > 0
    }

    T.Overlay.modal: Rectangle { color: Theme.dim }
    T.Overlay.modeless: Rectangle { color: "transparent" }
}
