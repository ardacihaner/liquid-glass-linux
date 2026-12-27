import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import LiquidGlass
import LiquidGlass.Controls
import Catalog

CatalogPage {
    id: page
    title: qsTr("Toggles")
    subtitle: qsTr("Switches, check boxes, radio buttons and segmented controls")

    CatalogSection {
        title: qsTr("Switches")

        FormRow {
            label: qsTr("Wi-Fi")
            trailing: true
            Switch { checked: true }
        }
        FormRow {
            label: qsTr("Bluetooth")
            trailing: true
            Switch { }
        }
        FormRow {
            label: qsTr("AirDrop")
            detail: qsTr("Not available")
            trailing: true
            Switch { enabled: false }
        }
        FormRow {
            label: qsTr("With label:")
            Switch { text: qsTr("Show in menu bar"); checked: true }
        }
    }

    CatalogSection {
        title: qsTr("Check Boxes")

        FormRow {
            label: qsTr("Files:")
            ColumnLayout {
                spacing: 2
                CheckBox { text: qsTr("Show hidden files"); checked: true }
                CheckBox { text: qsTr("Show path bar") }
                CheckBox { text: qsTr("Sort folders first"); tristate: true; checkState: Qt.PartiallyChecked }
                CheckBox { text: qsTr("Show status bar"); enabled: false; checked: true }
            }
        }
    }

    CatalogSection {
        title: qsTr("Radio Buttons")

        FormRow {
            label: qsTr("Sort by:")
            ColumnLayout {
                spacing: 2
                ButtonGroup { id: sortGroup }
                RadioButton { text: qsTr("Name"); checked: true; ButtonGroup.group: sortGroup }
                RadioButton { text: qsTr("Date Modified"); ButtonGroup.group: sortGroup }
                RadioButton { text: qsTr("Size"); ButtonGroup.group: sortGroup }
                RadioButton { text: qsTr("Kind"); enabled: false; ButtonGroup.group: sortGroup }
            }
        }
        FormRow {
            label: qsTr("Appearance:")
            ButtonGroup { id: appearanceGroup }
            RadioButton { text: qsTr("Automatic"); checked: Theme.colorScheme === "auto"; ButtonGroup.group: appearanceGroup; onClicked: Theme.colorScheme = "auto" }
            RadioButton { text: qsTr("Light"); checked: Theme.colorScheme === "light"; ButtonGroup.group: appearanceGroup; onClicked: Theme.colorScheme = "light" }
            RadioButton { text: qsTr("Dark"); checked: Theme.colorScheme === "dark"; ButtonGroup.group: appearanceGroup; onClicked: Theme.colorScheme = "dark" }
        }
    }

    CatalogSection {
        title: qsTr("Segmented Controls")

        FormRow {
            label: qsTr("Text:")
            TabBar {
                currentIndex: 2
                Layout.preferredWidth: 320
                TabButton { text: qsTr("Day") }
                TabButton { text: qsTr("Week") }
                TabButton { text: qsTr("Month") }
                TabButton { text: qsTr("Year") }
            }
        }
        FormRow {
            label: qsTr("Icons:")
            TabBar {
                Layout.preferredWidth: 132
                TabButton { icon.name: "view-list-icons"; display: AbstractButton.IconOnly }
                TabButton { icon.name: "view-list-details"; display: AbstractButton.IconOnly }
                TabButton { icon.name: "view-list-tree"; display: AbstractButton.IconOnly }
            }
        }
        FormRow {
            label: qsTr("Disabled:")
            TabBar {
                enabled: false
                Layout.preferredWidth: 200
                TabButton { text: qsTr("On") }
                TabButton { text: qsTr("Off") }
            }
        }
    }
}
