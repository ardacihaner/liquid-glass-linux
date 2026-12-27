import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Text Fields")
    subtitle: qsTr("Text fields, search fields, pop-up buttons and text views")

    CatalogSection {
        title: qsTr("Fields")

        FormRow {
            label: qsTr("Name:")
            TextField { text: qsTr("Holiday Photos"); Layout.fillWidth: true }
        }
        FormRow {
            label: qsTr("Email:")
            TextField { placeholderText: qsTr("name@example.com"); Layout.fillWidth: true; inputMethodHints: Qt.ImhEmailCharactersOnly }
        }
        FormRow {
            label: qsTr("Password:")
            TextField { placeholderText: qsTr("Required"); echoMode: TextInput.Password; Layout.fillWidth: true }
        }
        FormRow {
            label: qsTr("Search:")
            TextField {
                id: search
                placeholderText: qsTr("Search")
                leftPadding: 30
                Layout.fillWidth: true
                background: Rectangle {
                    implicitHeight: Theme.controlHeight
                    radius: height / 2
                    color: Theme.tertiaryFill
                    border.width: search.activeFocus ? 2 : 0
                    border.color: Theme.focusRing
                }
                IconImage {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "edit-find"
                    sourceSize: Qt.size(14, 14)
                    color: Theme.secondaryLabel
                }
            }
        }
        FormRow {
            label: qsTr("Disabled:")
            TextField { text: qsTr("Read only"); enabled: false; Layout.fillWidth: true }
        }
    }

    CatalogSection {
        title: qsTr("Pop-Up Buttons")

        FormRow {
            label: qsTr("Sort by:")
            ComboBox {
                model: [qsTr("Name"), qsTr("Kind"), qsTr("Date Modified"), qsTr("Size"), qsTr("Tags")]
                currentIndex: 2
                Layout.preferredWidth: 200
            }
        }
        FormRow {
            label: qsTr("Font size:")
            ComboBox {
                editable: true
                model: ["9", "10", "11", "12", "13", "14", "18", "24", "36"]
                currentIndex: 4
                Layout.preferredWidth: 100
            }
            Label { text: qsTr("pt"); color: Theme.secondaryLabel }
        }
        FormRow {
            label: qsTr("Disabled:")
            ComboBox { model: [qsTr("Automatic")]; enabled: false; Layout.preferredWidth: 200 }
        }
    }

    CatalogSection {
        title: qsTr("Text View")

        FormRow {
            wide: true
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                TextArea {
                    wrapMode: TextEdit.Wrap
                    text: qsTr("Liquid glass is a material that bends the content behind it. Near the rim the surface curves, so the backdrop is refracted along the edge, while the centre stays clear and slightly frosted.\n\nShapes that come close melt into each other.")
                }
            }
        }
    }
}
