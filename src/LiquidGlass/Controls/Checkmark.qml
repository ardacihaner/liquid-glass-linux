import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property color color: Theme.accentText
    property real lineWidth: 1.8
    width: 10
    height: 10
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: root.color
        strokeWidth: root.lineWidth
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: root.width * 0.1; startY: root.height * 0.55
        PathLine { x: root.width * 0.4; y: root.height * 0.85 }
        PathLine { x: root.width * 0.92; y: root.height * 0.15 }
    }
}
