import QtQuick
import QtQuick.Shapes

// A chevron: "right", "down", or "updown" (pop-up buttons).
Shape {
    id: root
    property string direction: "right"
    property color color: Theme.label
    property real lineWidth: 1.5
    // Fixed size from the direction: a Shape's implicit size follows its path.
    readonly property real w: direction === "updown" ? 8 : direction === "right" ? 6 : 10
    readonly property real h: direction === "updown" ? 12 : direction === "right" ? 10 : 6
    width: w
    height: h
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: root.color
        strokeWidth: root.lineWidth
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathPolyline {
            path: root.direction === "right"
                ? [Qt.point(1, 1), Qt.point(root.w - 1, root.h / 2), Qt.point(1, root.h - 1)]
                : root.direction === "down"
                ? [Qt.point(1, 1), Qt.point(root.w / 2, root.h - 1), Qt.point(root.w - 1, 1)]
                : [Qt.point(1, root.h * 0.38), Qt.point(root.w / 2, 1), Qt.point(root.w - 1, root.h * 0.38)]
        }
    }
    ShapePath {
        strokeColor: root.direction === "updown" ? root.color : "transparent"
        strokeWidth: root.lineWidth
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathPolyline {
            path: [Qt.point(1, root.h * 0.62), Qt.point(root.w / 2, root.h - 1), Qt.point(root.w - 1, root.h * 0.62)]
        }
    }
}
