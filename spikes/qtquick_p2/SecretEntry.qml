import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: entry
    required property string purpose
    property Item visibleLabel: null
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
        // Qt 6.10 exposes the explicit label relation through Windows UI Automation.
        // Keep the inherited accessible name as the fallback on earlier kits.
        Component.onCompleted: {
            if (entry.visibleLabel && Accessible.labelledBy !== undefined)
                Accessible.labelledBy = entry.visibleLabel
        }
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
