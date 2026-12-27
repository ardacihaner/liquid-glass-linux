import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import QtQuick.Shapes
import LiquidGlass

ApplicationWindow {
    id: window

    property var images: []
    property real initialScroll: 0
    property real initialGap: 12
    property bool animateMerging: false
    property string preset: "regular"
    property string lensPos: ""
    property real lensSize: 150
    property bool showPanel: true

    width: 1180
    height: 800
    visible: true
    color: "#0e0e10"
    title: "Liquid Glass Gallery"

    readonly property color labelColor: "#f4f4f6"

    // Controls (check boxes, sliders) take the window's font.
    font: Typography.footnote

    GlassMaterial {
        id: glass
        Component.onCompleted: {
            switch (window.preset) {
            case "clear":
                blur = 0; tint = Qt.rgba(1, 1, 1, 0.04); darkTint = Qt.rgba(0, 0, 0, 0.12)
                saturation = 1.2
                break
            case "frosted":
                blur = 28; tint = Qt.rgba(1, 1, 1, 0.3); darkTint = Qt.rgba(0.06, 0.06, 0.08, 0.4)
                break
            case "strong":
                refraction = 48; bezel = 40; dispersion = 0.45; blur = 4; specular = 1.1
                break
            case "dark":
                adaptive = false; tint = Qt.rgba(0.05, 0.05, 0.07, 0.45)
                break
            }
        }
    }

    // A dark HUD panel: dense, always dark, so its many controls stay light.
    GlassMaterial {
        id: panelGlass
        refraction: glass.refraction
        bezel: glass.bezel
        dispersion: glass.dispersion
        blur: Math.max(24, glass.blur)
        saturation: glass.saturation
        specular: glass.specular
        lightAngle: glass.lightAngle
        adaptive: false
        tint: Qt.rgba(0.07, 0.07, 0.09, 0.5)
        darkTint: tint
    }

    // ---------------------------------------------------------------- content

    Flickable {
        id: page
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.height
        boundsBehavior: Flickable.StopAtBounds
        // Applied once the content has its height.
        property bool _scrolled: window.initialScroll <= 0
        onContentHeightChanged: {
            if (!_scrolled && contentHeight > height + 1) {
                contentY = Math.min(window.initialScroll, contentHeight - height)
                _scrolled = contentHeight - height >= window.initialScroll
            }
        }

        ScrollBar.vertical: ScrollBar { }

        Column {
            id: column
            width: page.width
            spacing: 0

            Item { width: 1; height: 92 }

            Text {
                x: 32
                text: "Library"
                color: "white"
                font: Typography.largeTitle
            }
            Text {
                x: 32
                bottomPadding: 18
                text: "24 Photos"
                color: "#a0a0a8"
                font: Typography.subheadline
            }

            Grid {
                id: grid
                columns: 4
                spacing: 3
                readonly property real cell: (page.width - (columns - 1) * spacing) / columns
                Repeater {
                    // Repeat the images to fill a few rows.
                    model: {
                        if (window.images.length === 0)
                            return 24
                        const out = []
                        for (let i = 0; i < 24; ++i)
                            out.push(window.images[(i * 7) % window.images.length])
                        return out
                    }
                    delegate: Item {
                        required property var modelData
                        required property int index
                        width: grid.cell
                        height: grid.cell
                        Rectangle {
                            anchors.fill: parent
                            visible: typeof modelData !== "string"
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.hsva((index * 0.13) % 1, 0.7, 0.95, 1) }
                                GradientStop { position: 1; color: Qt.hsva((index * 0.13 + 0.2) % 1, 0.8, 0.5, 1) }
                            }
                        }
                        Image {
                            anchors.fill: parent
                            visible: typeof modelData === "string"
                            source: visible ? modelData : ""
                            sourceSize: Qt.size(grid.cell * 1.5, grid.cell * 1.5)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: false
                            cache: true
                        }
                    }
                }
            }

            Rectangle {
                width: page.width
                height: textColumn.height + 120
                color: "#f5f5f7"
                Column {
                    id: textColumn
                    x: 48
                    y: 48
                    width: parent.width - 96
                    spacing: 14
                    Text {
                        text: "About Liquid Glass"
                        font: Typography.title1
                        color: "#111"
                    }
                    Repeater {
                        model: [
                            "Liquid glass is a material that bends the content behind it. Near the rim the surface curves, so the backdrop is refracted along the edge, while the centre stays clear and slightly frosted.",
                            "Each pixel computes the signed distance to the shape, offsets the backdrop along the outward normal inside the bezel, mixes in a blurred copy, raises saturation, adds a tint and lights the rim from one direction.",
                            "Shapes that come close melt into each other through a smooth union of their distance fields. The cost is one offscreen copy of the backdrop under the glass, one blur, and one fragment shader."
                        ]
                        Text {
                            required property string modelData
                            width: textColumn.width
                            text: modelData
                            wrapMode: Text.WordWrap
                            font: Typography.body
                            lineHeight: 1.3
                            color: "#333"
                        }
                    }
                    Row {
                        spacing: 12
                        Repeater {
                            model: ["#ff3b30", "#ff9500", "#ffcc00", "#34c759", "#007aff", "#af52de"]
                            Rectangle {
                                required property string modelData
                                width: 72; height: 72; radius: 18
                                color: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- toolbar

    // Check box for glass: a single-tone outline, or an accent fill. Adaptive
    // content recolours grey pixels to one colour, so the Basic style's white
    // box with a dark check would become a blank square.
    component GlassCheckBox: CheckBox {
        id: check
        indicator: Rectangle {
            x: check.leftPadding
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 18
            implicitHeight: 18
            radius: 5
            color: check.checked ? "#0a84ff" : "transparent"
            border.width: check.checked ? 0 : 1.5
            border.color: Qt.rgba(1, 1, 1, 0.75)
            Shape {
                anchors.fill: parent
                visible: check.checked
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "white"
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: 4.5; startY: 9.5
                    PathLine { x: 7.5; y: 12.5 }
                    PathLine { x: 13.5; y: 5.5 }
                }
            }
        }
    }

    component GlassButton: ToolButton {
        id: btn
        property string iconName
        implicitWidth: 44
        implicitHeight: 44
        icon.name: iconName
        icon.width: 20
        icon.height: 20
        icon.color: window.labelColor
        display: AbstractButton.IconOnly
        background: Rectangle {
            radius: height / 2
            color: btn.down ? Qt.rgba(1, 1, 1, 0.22) : btn.hovered ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
        }
    }

    GlassContainer {
        id: toolbar
        source: page
        material: glass
        x: 16
        y: 16
        width: window.width - 32
        height: 52
        spacing: 18

        GlassShape {
            id: backShape
            width: 52; height: 52
            GlassButton { anchors.centerIn: parent; iconName: "go-previous" }
        }

        GlassShape {
            id: segShape
            width: 330; height: 52
            x: (toolbar.width - width) / 2
            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 2
                Repeater {
                    model: ["Years", "Months", "All Photos"]
                    delegate: AbstractButton {
                        id: seg
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        checkable: true
                        autoExclusive: true
                        checked: index === 2
                        contentItem: Text {
                            text: seg.modelData
                            color: window.labelColor
                            font: Typography.font(Typography.Subheadline, seg.checked ? Font.DemiBold : Font.Medium)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: height / 2
                            color: seg.checked ? Qt.rgba(1, 1, 1, 0.24) : "transparent"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                    }
                }
            }
        }

        GlassShape {
            id: actionsShape
            width: 100; height: 52
            x: toolbar.width - width
            Row {
                anchors.centerIn: parent
                spacing: 2
                GlassButton { iconName: "edit-select-all" }
                GlassButton {
                    iconName: "configure"
                    checkable: true
                    checked: panel.visible
                    onClicked: panel.visible = !panel.visible
                }
            }
        }
    }

    // ---------------------------------------------------------------- tab bar

    GlassContainer {
        id: tabbar
        source: page
        material: glass
        width: tabShape.width + searchShape.width + gap
        height: 64
        x: (window.width - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        spacing: 22

        property real gap: window.initialGap

        GlassShape {
            id: tabShape
            width: 420; height: 64
            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 0
                Repeater {
                    model: [
                        { label: "Library", icon: "folder-pictures" },
                        { label: "For You", icon: "favorite" },
                        { label: "Albums", icon: "folder-images" },
                        { label: "Search", icon: "search" }
                    ]
                    delegate: AbstractButton {
                        id: tab
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        checkable: true
                        autoExclusive: true
                        checked: index === 0
                        contentItem: Column {
                            spacing: 2
                            topPadding: 6
                            IconImage {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 22; height: 22
                                sourceSize: Qt.size(22, 22)
                                name: tab.modelData.icon
                                color: tab.checked ? "#0a84ff" : window.labelColor
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tab.modelData.label
                                color: tab.checked ? "#0a84ff" : window.labelColor
                                font: Typography.custom(10, Font.DemiBold)
                            }
                        }
                        background: Rectangle {
                            radius: height / 2
                            color: tab.checked ? Qt.rgba(1, 1, 1, 0.20) : "transparent"
                        }
                    }
                }
            }
        }

        GlassShape {
            id: searchShape
            width: 64; height: 64
            x: tabShape.width + tabbar.gap
            GlassButton { anchors.centerIn: parent; iconName: "search" }
        }

        SequentialAnimation on gap {
            id: mergeAnim
            running: window.animateMerging
            loops: Animation.Infinite
            NumberAnimation { to: -40; duration: 900; easing.type: Easing.InOutCubic }
            PauseAnimation { duration: 300 }
            NumberAnimation { to: 12; duration: 900; easing.type: Easing.InOutCubic }
            PauseAnimation { duration: 600 }
        }
    }

    // ---------------------------------------------------------------- lens

    LiquidGlass {
        id: lens
        source: page
        material: glass
        width: window.lensSize
        height: window.lensSize
        x: window.lensPos ? Number(window.lensPos.split(",")[0]) : window.width - 260
        y: window.lensPos ? Number(window.lensPos.split(",")[1]) : window.height - 330
        // Children go to the glass content; drag the glass itself.
        DragHandler { target: lens }
    }

    // ---------------------------------------------------------------- material panel

    LiquidGlass {
        id: panel
        source: page
        material: panelGlass
        visible: window.showPanel
        radius: 26
        width: 300
        height: panelLayout.implicitHeight + 36
        x: 16
        y: 200

        component Field: RowLayout {
            id: field
            property alias label: lbl.text
            property alias from: slider.from
            property alias to: slider.to
            property alias value: slider.value
            property int decimals: 0
            property string unit: ""
            signal moved(real value)
            Layout.fillWidth: true
            spacing: 8
            Text {
                id: lbl
                Layout.preferredWidth: 92
                color: window.labelColor
                font: Typography.footnote
            }
            Slider {
                id: slider
                Layout.fillWidth: true
                onMoved: field.moved(value)
            }
            Text {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: slider.value.toFixed(field.decimals) + (field.unit ? " " + field.unit : "")
                color: window.labelColor
                font: Typography.font(Typography.Footnote, Font.Normal, { "tnum": 1 })
            }
        }

        ColumnLayout {
            id: panelLayout
            anchors.fill: parent
            anchors.margins: 18
            spacing: 2

            Text {
                text: "Material"
                color: window.labelColor
                font: Typography.font(Typography.Subheadline, Font.DemiBold)
                bottomPadding: 6
            }
            Field { label: "Refraction:"; from: -40; to: 60; value: glass.refraction; unit: "px"; onMoved: v => glass.refraction = v }
            Field { label: "Bezel:"; from: 2; to: 60; value: glass.bezel; unit: "px"; onMoved: v => glass.bezel = v }
            Field { label: "Dispersion:"; from: 0; to: 1; value: glass.dispersion; decimals: 2; onMoved: v => glass.dispersion = v }
            Field { label: "Blur:"; from: 0; to: 64; value: glass.blur; unit: "px"; onMoved: v => glass.blur = v }
            Field { label: "Frost:"; from: 0; to: 1; value: glass.frost; decimals: 2; onMoved: v => glass.frost = v }
            Field { label: "Saturation:"; from: 0; to: 3; value: glass.saturation; decimals: 2; onMoved: v => glass.saturation = v }
            Field { label: "Specular:"; from: 0; to: 2; value: glass.specular; decimals: 2; onMoved: v => glass.specular = v }
            Field { label: "Light angle:"; from: -180; to: 180; value: glass.lightAngle; unit: "°"; onMoved: v => glass.lightAngle = v }
            GlassCheckBox {
                text: "Adaptive tint"
                checked: glass.adaptive
                onToggled: glass.adaptive = checked
                palette.windowText: window.labelColor
            }
            GlassCheckBox {
                text: "Animate merging"
                checked: mergeAnim.running
                onToggled: {
                    mergeAnim.running = checked
                    if (!checked)
                        tabbar.gap = 12
                }
                palette.windowText: window.labelColor
            }
        }
    }
}
