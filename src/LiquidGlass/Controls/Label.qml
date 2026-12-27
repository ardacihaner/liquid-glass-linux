import QtQuick
import QtQuick.Templates as T

T.Label {
    id: control
    color: enabled ? Theme.label : Theme.tertiaryLabel
    linkColor: Theme.accent
}
