import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: entry
    required property string purpose
    property alias text: editor.text
    property int maxLength: 256
    signal accepted()

    function clear() {
        editor.clear()
        visibility.checked = false
    }

    AccessibleTextField {
        id: editor
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        fieldPurpose: entry.purpose
        echoMode: visibility.checked ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        maximumLength: entry.maxLength
        onAccepted: entry.accepted()
    }
    StudioButton {
        id: visibility
        checkable: true
        text: checked ? "Hide" : "Show"
        Accessible.name: text + " " + entry.purpose.toLowerCase()
    }
}
