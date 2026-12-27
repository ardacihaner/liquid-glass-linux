import QtQuick
import LiquidGlass

// Background of pop-ups: glass over the window content in an
// ApplicationWindow, a plain panel elsewhere.
Item {
    id: root
    property real radius: Theme.menuRadius
    property GlassMaterial material: Theme.popupMaterial

    // Pop-ups live in the window overlay. ApplicationWindow's content sits in
    // a sibling of the overlay, so it can be the backdrop without containing
    // the glass. A plain Window has no such item.
    readonly property Item backdrop: {
        const w = Window.window
        const content = w ? w.contentItem : null
        const control = content ? content.parent : null
        return control && control.objectName === "ApplicationWindowContentControl" ? control : null
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.backdrop ? glass : plain
    }

    Component {
        id: glass
        LiquidGlass {
            source: root.backdrop
            radius: root.radius
            material: root.material
            adaptiveContent: false
            backdropColor: Theme.windowBackground
        }
    }

    Component {
        id: plain
        Rectangle {
            radius: root.radius
            color: Theme.dark ? "#2c2c2e" : "#fbfbfd"
            border.color: Theme.separator
        }
    }
}
