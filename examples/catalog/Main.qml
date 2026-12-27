import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls

// Liquid Glass Catalog: Apple HIG components, one page each, in a window laid
// out as in macOS 26: a floating glass sidebar and glass toolbar controls over
// content that scrolls beneath them.
ApplicationWindow {
    id: window

    // Set from the command line
    property string startPage: "materials"
    property string appearance: "auto"
    property string openOnStart: ""
    property url image

    property string currentPage: ""
    property bool sidebarShown: true
    readonly property real contentLeading: sidebar.x + sidebar.width
    readonly property var current: pages.find(p => p.id === currentPage) ?? pages[0]
    readonly property Flickable currentFlickable: pageLoader.item as Flickable

    readonly property var pages: [
        { id: "materials", title: qsTr("Materials"), icon: "draw-circle", section: qsTr("Liquid Glass"), file: "pages/MaterialsPage.qml" },
        { id: "glass", title: qsTr("Glass Controls"), icon: "view-preview", section: qsTr("Liquid Glass"), file: "pages/GlassControlsPage.qml" },
        { id: "buttons", title: qsTr("Buttons"), icon: "input-mouse", section: qsTr("Controls"), file: "pages/ButtonsPage.qml" },
        { id: "toggles", title: qsTr("Toggles"), icon: "checkbox", section: qsTr("Controls"), file: "pages/TogglesPage.qml" },
        { id: "sliders", title: qsTr("Sliders and Progress"), icon: "configure", section: qsTr("Controls"), file: "pages/SlidersPage.qml" },
        { id: "text", title: qsTr("Text Fields"), icon: "edit-rename", section: qsTr("Controls"), file: "pages/TextFieldsPage.qml" },
        { id: "menus", title: qsTr("Menus"), icon: "application-menu", section: qsTr("Controls"), file: "pages/MenusPage.qml" },
        { id: "lists", title: qsTr("Lists"), icon: "view-list-details", section: qsTr("Views"), file: "pages/ListsPage.qml" },
        { id: "alerts", title: qsTr("Alerts and Sheets"), icon: "dialog-messages", section: qsTr("Views"), file: "pages/AlertsPage.qml" },
        { id: "typography", title: qsTr("Typography"), icon: "font", section: qsTr("Foundations"), file: "pages/TypographyPage.qml" },
        { id: "color", title: qsTr("Color"), icon: "color-management", section: qsTr("Foundations"), file: "pages/ColorsPage.qml" }
    ]
    readonly property var sections: [qsTr("Liquid Glass"), qsTr("Controls"), qsTr("Views"), qsTr("Foundations")]
    readonly property var matches: {
        const q = searchField.text.trim().toLowerCase()
        return pages.filter(p => q === "" || p.title.toLowerCase().includes(q) || p.section.toLowerCase().includes(q))
    }

    function select(id) {
        if (!pages.some(p => p.id === id))
            id = pages[0].id
        currentPage = id
    }
    function step(delta) {
        const list = matches.length > 0 ? matches : pages
        const i = list.findIndex(p => p.id === currentPage)
        select(list[(i + delta + list.length) % list.length].id)
    }

    width: 1180
    height: 800
    minimumWidth: 760
    minimumHeight: 520
    visible: true
    title: current.title + " — " + qsTr("Liquid Glass Catalog")

    Component.onCompleted: {
        Theme.colorScheme = ["auto", "light", "dark"].includes(appearance) ? appearance : "auto"
        select(startPage)
    }

    Shortcut { sequences: [StandardKey.Find]; onActivated: searchField.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+Down"; onActivated: window.step(1) }
    Shortcut { sequence: "Ctrl+Up"; onActivated: window.step(-1) }
    Shortcut { sequence: "Ctrl+Alt+S"; onActivated: window.sidebarShown = !window.sidebarShown }

    // Everything the glass refracts: the page and the scroll edge effect.
    Item {
        id: backdrop
        anchors.fill: parent

        Loader {
            id: pageLoader
            anchors.fill: parent
            active: window.currentPage !== ""
            source: Qt.resolvedUrl(window.current.file)
            onLoaded: {
                item.leading = Qt.binding(() => window.contentLeading)
                item.image = window.image
                item.openOnStart = window.openOnStart
                window.openOnStart = ""
            }
        }

        // Scroll edge effect: content fades out under the toolbar.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 64
            opacity: window.currentFlickable && window.currentFlickable.contentY > 4 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animation } }
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.windowBackground }
                GradientStop { position: 0.55; color: Qt.rgba(Theme.windowBackground.r, Theme.windowBackground.g, Theme.windowBackground.b, 0.7) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    // Sidebar
    GlassMaterial {
        id: sidebarMaterial
        refraction: 18
        bezel: 20
        dispersion: 0.1
        blur: 22
        frost: 1
        saturation: 1.8
        adaptive: false
        tint: Theme.dark ? Qt.rgba(0.14, 0.14, 0.15, 0.78) : Qt.rgba(0.97, 0.97, 0.98, 0.5)
        darkTint: tint
        specular: 0.55
        edgeLight: Theme.dark ? 0.1 : 0.18
        innerShadow: 0.05
        shadowColor: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.16)
        shadowRadius: 24
        shadowOffset: 6
    }

    LiquidGlass {
        id: sidebar
        source: backdrop
        material: sidebarMaterial
        adaptiveContent: false
        backdropColor: Theme.windowBackground
        radius: 18
        x: window.sidebarShown ? 8 : -width - 24
        y: 8
        width: 232
        height: window.height - 16
        Behavior on x { SpringAnimation { spring: 3; damping: 0.4; epsilon: 0.25 } }

        Flickable {
            anchors.fill: parent
            anchors.topMargin: 14
            anchors.bottomMargin: 10
            contentHeight: sidebarColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: sidebarColumn
                width: parent.width
                spacing: 0

                Repeater {
                    model: window.sections
                    ColumnLayout {
                        id: group
                        required property string modelData
                        readonly property var items: window.matches.filter(p => p.section === modelData)
                        visible: items.length > 0
                        spacing: 1
                        Layout.fillWidth: true
                        Layout.bottomMargin: 10

                        Label {
                            text: group.modelData
                            font: Theme.smallEmphasized
                            color: Theme.secondaryLabel
                            Layout.leftMargin: 18
                            Layout.bottomMargin: 3
                        }
                        Repeater {
                            model: group.items
                            ItemDelegate {
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.title
                                icon.name: modelData.icon
                                icon.color: highlighted ? Theme.accentText : Theme.accent
                                highlighted: window.currentPage === modelData.id
                                onClicked: window.select(modelData.id)
                            }
                        }
                    }
                }

                Label {
                    visible: window.matches.length === 0
                    text: qsTr("No Results")
                    color: Theme.secondaryLabel
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 24
                }
            }
        }
    }

    // Toolbar
    GlassMaterial {
        id: toolbarMaterial
        refraction: 14
        bezel: 14
        dispersion: 0.18
        blur: 6
        saturation: 1.6
        specular: 0.8
        shadowColor: Qt.rgba(0, 0, 0, Theme.dark ? 0.35 : 0.14)
        shadowRadius: 16
        shadowOffset: 4
    }

    GlassContainer {
        id: toolbar
        source: backdrop
        material: toolbarMaterial
        backdropColor: Theme.windowBackground
        spacing: 10
        x: Math.max(12, window.contentLeading + 12)
        y: 12
        width: window.width - x - 14
        height: 40

        GlassShape {
            id: sidebarShape
            width: 40
            height: 40
            ToolButton {
                anchors.centerIn: parent
                icon.name: "sidebar-show-symbolic"
                checkable: false
                onClicked: window.sidebarShown = !window.sidebarShown
                ToolTip.text: window.sidebarShown ? qsTr("Hide Sidebar") : qsTr("Show Sidebar")
                ToolTip.visible: hovered
                ToolTip.delay: 600
            }
        }

        GlassShape {
            id: navShape
            x: sidebarShape.width + 10
            width: 76
            height: 40
            Row {
                anchors.centerIn: parent
                ToolButton {
                    icon.name: "go-previous"
                    onClicked: window.step(-1)
                    ToolTip.text: qsTr("Previous Page")
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                }
                ToolButton {
                    icon.name: "go-next"
                    onClicked: window.step(1)
                    ToolTip.text: qsTr("Next Page")
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                }
            }
        }

        GlassShape {
            id: appearanceShape
            x: searchShape.x - width - 10
            width: 40
            height: 40
            ToolButton {
                id: appearanceButton
                anchors.centerIn: parent
                icon.name: Theme.dark ? "weather-clear-night-symbolic" : "weather-clear-symbolic"
                onClicked: appearanceMenu.popup(appearanceButton, 0, appearanceButton.height + 8)
                ToolTip.text: qsTr("Appearance")
                ToolTip.visible: hovered && !appearanceMenu.visible
                ToolTip.delay: 600

                Menu {
                    id: appearanceMenu
                    MenuItem { text: qsTr("Automatic"); checkable: true; checked: Theme.colorScheme === "auto"; onTriggered: Theme.colorScheme = "auto" }
                    MenuItem { text: qsTr("Light"); checkable: true; checked: Theme.colorScheme === "light"; onTriggered: Theme.colorScheme = "light" }
                    MenuItem { text: qsTr("Dark"); checkable: true; checked: Theme.colorScheme === "dark"; onTriggered: Theme.colorScheme = "dark" }
                }
            }
        }

        GlassShape {
            id: searchShape
            width: searchField.activeFocus || searchField.text !== "" ? 260 : 200
            x: toolbar.width - width
            height: 40
            Behavior on width { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.25 } }

            IconImage {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                name: "edit-find"
                sourceSize: Qt.size(16, 16)
                color: Theme.label
            }
            TextField {
                id: searchField
                anchors.left: searchIcon.right
                anchors.right: clearButton.visible ? clearButton.left : parent.right
                anchors.rightMargin: clearButton.visible ? 0 : 12
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 6
                placeholderText: qsTr("Search")
                background: Item { }
                Keys.onEscapePressed: { text = ""; focus = false }
                onAccepted: if (window.matches.length > 0) window.select(window.matches[0].id)
            }
            ToolButton {
                id: clearButton
                visible: searchField.text !== ""
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                icon.name: "edit-clear-locationbar-rtl"
                icon.width: 14
                icon.height: 14
                onClicked: searchField.text = ""
            }
        }
    }

    // Inline title once the large title has scrolled away
    Label {
        x: toolbar.x + navShape.x + navShape.width + 16
        anchors.verticalCenter: toolbar.verticalCenter
        width: toolbar.x + appearanceShape.x - x - 16
        elide: Text.ElideRight
        text: window.current.title
        font: Theme.headline
        opacity: window.currentFlickable && window.currentFlickable.contentY > 44 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animation } }
    }
}
