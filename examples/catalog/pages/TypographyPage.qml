import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Typography")
    subtitle: Typography.usesSFPro ? qsTr("SF Pro") : qsTr("Inter, in place of SF Pro")

    readonly property var weights: [
        [qsTr("Ultralight"), Font.ExtraLight], [qsTr("Thin"), Font.Thin], [qsTr("Light"), Font.Light],
        [qsTr("Regular"), Font.Normal], [qsTr("Medium"), Font.Medium], [qsTr("Semibold"), Font.DemiBold],
        [qsTr("Bold"), Font.Bold], [qsTr("Heavy"), Font.ExtraBold], [qsTr("Black"), Font.Black]
    ]
    function weightName(w) {
        let best = weights[0]
        for (const entry of weights)
            if (Math.abs(entry[1] - w) < Math.abs(best[1] - w))
                best = entry
        return best[0]
    }

    CatalogSection {
        title: qsTr("Text Styles")

        FormRow {
            label: qsTr("Sizes:")
            TabBar {
                Layout.preferredWidth: 180
                currentIndex: Typography.scale < 1 ? 1 : 0
                TabButton { text: qsTr("iOS"); onClicked: Typography.scale = 1 }
                TabButton { text: qsTr("macOS"); onClicked: Typography.scale = 0.77 }
            }
        }

        Repeater {
            model: [
                [qsTr("Large Title"), Typography.largeTitle],
                [qsTr("Title 1"), Typography.title1],
                [qsTr("Title 2"), Typography.title2],
                [qsTr("Title 3"), Typography.title3],
                [qsTr("Headline"), Typography.headline],
                [qsTr("Body"), Typography.body],
                [qsTr("Callout"), Typography.callout],
                [qsTr("Subheadline"), Typography.subheadline],
                [qsTr("Footnote"), Typography.footnote],
                [qsTr("Caption 1"), Typography.caption1],
                [qsTr("Caption 2"), Typography.caption2]
            ]
            FormRow {
                id: styleRow
                required property var modelData
                label: modelData[0]
                detail: qsTr("%1 px, %2").arg(modelData[1].pixelSize).arg(page.weightName(modelData[1].weight))
                Text {
                    text: qsTr("The quick brown fox jumps over the lazy dog")
                    font: styleRow.modelData[1]
                    color: Theme.label
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                    Layout.fillWidth: true
                }
            }
        }
    }

    CatalogSection {
        title: qsTr("Weights")

        Repeater {
            model: page.weights
            FormRow {
                id: weightRow
                required property var modelData
                label: modelData[0]
                Text {
                    text: qsTr("Liquid Glass")
                    font: Typography.custom(22, weightRow.modelData[1])
                    color: Theme.label
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    CatalogSection {
        title: qsTr("Figures")

        FormRow {
            label: qsTr("Proportional:")
            Column {
                Text { text: "1,111.11"; font: Typography.custom(17); color: Theme.label }
                Text { text: "8,888.88"; font: Typography.custom(17); color: Theme.label }
            }
        }
        FormRow {
            label: qsTr("Tabular:")
            Column {
                Text { text: "1,111.11"; font: Typography.custom(17, Font.Normal, false, { "tnum": 1 }); color: Theme.label }
                Text { text: "8,888.88"; font: Typography.custom(17, Font.Normal, false, { "tnum": 1 }); color: Theme.label }
            }
        }
        FormRow {
            label: qsTr("Italic:")
            Text { text: qsTr("Liquid Glass"); font: Typography.custom(17, Font.Normal, true); color: Theme.label }
        }
    }
}
