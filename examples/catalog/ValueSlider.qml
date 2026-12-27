import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls

// A slider with its value, in tabular figures, on the right.
RowLayout {
    id: vs
    property alias value: slider.value
    property alias from: slider.from
    property alias to: slider.to
    property int decimals: 0
    property string unit: ""
    spacing: 10
    Layout.fillWidth: true
    Slider {
        id: slider
        Layout.fillWidth: true
    }
    Label {
        text: vs.value.toFixed(vs.decimals) + (vs.unit ? " " + vs.unit : "")
        font: Typography.custom(13, Font.Normal, false, { "tnum": 1 })
        color: Theme.secondaryLabel
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: 52
    }
}
