import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Shared presentation-only confirmation. Parent owns all C++ commands.
StudioDialog {
    id: dialog
    property string question: ""
    property bool cobaltStyle: false
    property string acceptText: "Confirm"
    property string cancelName: ""
    property string acceptName: ""
    property bool canAccept: false
    property bool conditionRequired: false
    readonly property string conditionCode: conditionPicker.currentIndex < 0 ? "" : ["GOOD","MINOR_WEAR","NEEDS_ATTENTION"][conditionPicker.currentIndex]
    property Item restoreFocusTo: null
    property Item fallbackFocusTo: null
    signal confirmed()

    width: Math.min(480, parent ? parent.width - 80 : 480)
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    standardButtons: Dialog.NoButton
    // The modal starts on an explicit action. Tab and Shift+Tab stay within
    // the two buttons, skipping disabled confirmation safely.
    onOpened: {
        conditionPicker.currentIndex = -1
        Qt.callLater(function() {
            if(dialog.visible && cancelButton.visible)cancelButton.forceActiveFocus(Qt.TabFocusReason)
        })
    }
    onClosed: Qt.callLater(function() {
        if (dialog.restoreFocusTo && dialog.restoreFocusTo.visible &&
            dialog.restoreFocusTo.enabled)
            dialog.restoreFocusTo.forceActiveFocus(Qt.TabFocusReason)
        else if (dialog.fallbackFocusTo && dialog.fallbackFocusTo.visible)
            dialog.fallbackFocusTo.forceActiveFocus(Qt.TabFocusReason)
    })
    contentItem: ColumnLayout {
        spacing: 12
        Label {
            text: dialog.question
            color: dialog.cobaltStyle ? palette.cobaltInk : palette.navy
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            Accessible.name: text
        }
        ComboBox {
            id: conditionPicker
            objectName: dialog.conditionRequired ? "returnInspectionCondition" : ""
            visible: dialog.conditionRequired
            Layout.fillWidth: true
            model: ["Good","Minor wear","Needs attention"]
            currentIndex: -1
            Accessible.name: "Return inspection condition"
            Keys.onTabPressed: (event) => { if(acceptButton.enabled)acceptButton.forceActiveFocus(Qt.TabFocusReason);else cancelButton.forceActiveFocus(Qt.TabFocusReason);event.accepted=true }
            Keys.onBacktabPressed: (event) => {cancelButton.forceActiveFocus(Qt.BacktabFocusReason);event.accepted=true}
        }
        RowLayout {
            Button {
                id: cancelButton
                Layout.minimumHeight: dialog.cobaltStyle ? 44 : implicitHeight
                hoverEnabled: true
                background: Rectangle {
                    radius: dialog.cobaltStyle ? 6 : 4
                    color: dialog.cobaltStyle ? (parent.hovered ? palette.cobaltSelection : palette.surface) : (parent.down ? palette.neutralHover : palette.ice)
                    border.color: parent.activeFocus ? palette.cobaltInk : palette.cobaltBorder
                    border.width: parent.activeFocus ? 3 : 1
                }
                contentItem: Text {
                    text: parent.text
                    color: palette.cobaltInk
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font: parent.font
                }
                objectName: dialog.cancelName
                text: "Cancel"
                activeFocusOnTab: true
                Accessible.name: "Cancel " + dialog.title
                Keys.onTabPressed: (event) => {
                    if (dialog.conditionRequired) conditionPicker.forceActiveFocus(Qt.TabFocusReason)
                    else if (acceptButton.enabled) acceptButton.forceActiveFocus(Qt.TabFocusReason)
                    event.accepted = true
                }
                Keys.onBacktabPressed: (event) => {
                    if (acceptButton.enabled) acceptButton.forceActiveFocus(Qt.BacktabFocusReason)
                    else if(dialog.conditionRequired)conditionPicker.forceActiveFocus(Qt.BacktabFocusReason)
                    event.accepted = true
                }
                onClicked: dialog.close()
            }
            Item { Layout.fillWidth: true }
            Button {
                id: acceptButton
                Layout.minimumHeight: dialog.cobaltStyle ? 44 : implicitHeight
                hoverEnabled: true
                background: Rectangle {
                    radius: dialog.cobaltStyle ? 6 : 4
                    color: dialog.cobaltStyle ? (!parent.enabled ? palette.cobaltDisabled : parent.down ? palette.cobaltPressed : parent.hovered ? palette.cobaltHover : palette.cobaltAccent) : (parent.down ? palette.neutralHover : palette.ice)
                    border.color: parent.activeFocus ? palette.cobaltInk : palette.cobaltBorder
                    border.width: parent.activeFocus ? 3 : 1
                }
                contentItem: Text {
                    text: parent.text
                    color: dialog.cobaltStyle && parent.enabled ? "white" : palette.cobaltInk
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font: parent.font
                }
                objectName: dialog.acceptName
                text: dialog.acceptText
                activeFocusOnTab: true
                enabled: dialog.canAccept && (!dialog.conditionRequired || dialog.conditionCode !== "")
                Accessible.name: dialog.acceptText
                Keys.onTabPressed: (event) => {
                    cancelButton.forceActiveFocus(Qt.TabFocusReason)
                    event.accepted = true
                }
                Keys.onBacktabPressed: (event) => {
                    if(dialog.conditionRequired)conditionPicker.forceActiveFocus(Qt.BacktabFocusReason)
                    else cancelButton.forceActiveFocus(Qt.BacktabFocusReason)
                    event.accepted = true
                }
                onClicked: {
                    if (acceptButton.enabled) {
                        dialog.close()
                        dialog.confirmed()
                    }
                }
            }
        }
    }
    DesignTokens { id: palette }
}
