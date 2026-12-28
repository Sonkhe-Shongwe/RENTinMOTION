import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: access
    required property var client
    required property bool administrator
    property string selectedId: ""
    property bool creating: false
    property int page: 1
    property var selected: client.accounts.find(row => row.id === selectedId) || null
    readonly property var roles: ["customer", "rental_agent", "administrator"]
    readonly property var roleLabels: ["Customer", "Rental agent", "Administrator"]
    property string pendingAction: ""
    property string pendingSession: ""
    property string pendingAccount: ""
    readonly property string selectedName: selected?.displayName || ""
    readonly property bool canDelete: administrator && !!selected && !selected.currentAccount && selected.hasBookings === false
    readonly property string accountId: administrator ? selectedId : ""
    readonly property bool hasOtherSessions: client.accountSessions.some(session => !session.current)
    onAdministratorChanged: {
        selectedId = ""
        creating = false
        page = 1
    }
    onSelectedNameChanged: editName.text = selectedName

    clip: true
    contentWidth: width
    contentHeight: body.implicitHeight + 12
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    DesignTokens { id: colors }

    function refresh() {
        if (administrator) client.loadAccounts(search.text, page)
        else client.loadAccountSessions("")
    }

    function select(row) {
        creating = false
        selectedId = row.id
        editName.text = row.displayName
        role.currentIndex = roles.indexOf(row.role)
        enabledAccount.checked = row.enabled
        client.loadAccountSessions(row.id)
    }

    function confirmAction(action, sessionId) {
        pendingAction = action
        pendingSession = sessionId
        pendingAccount = accountId
        confirmation.open()
    }

    component Panel: Frame {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        padding: 12
        background: Rectangle { color: colors.surface; radius: colors.panelRadius; border.color: colors.overviewRule }
    }

    component Heading: Label {
        Layout.fillWidth: true
        font.pixelSize: 17
        font.weight: Font.DemiBold
        color: colors.overviewInk
        Accessible.role: Accessible.Heading
    }

    component Caption: Label {
        Layout.fillWidth: true
        color: colors.overviewMuted
        wrapMode: Text.Wrap
    }

    GridLayout {
        id: body
        width: Math.max(0, access.width - 12)
        columns: access.administrator && width >= 760 ? 2 : 1
        columnSpacing: 12
        rowSpacing: 12

        Panel {
            visible: access.administrator
            Layout.preferredWidth: 470
            contentItem: ColumnLayout {
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Heading { text: "Account register" }
                    StudioButton {
                        objectName: "connectedNewAccount"
                        text: access.creating ? "Cancel" : "New account"
                        enabled: !access.client.busy
                        onClicked: {
                            access.creating = !access.creating
                            if (access.creating) {
                                newName.clear()
                                newEmail.clear()
                                newRole.currentIndex = 0
                                newName.forceActiveFocus()
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    AccessibleTextField {
                        id: search
                        Layout.fillWidth: true
                        placeholderText: "Name or email"
                        fieldPurpose: "Search accounts"
                        maximumLength: 120
                        onAccepted: if (!access.client.busy) { access.page = 1; access.refresh() }
                    }
                    StudioButton {
                        text: "Search"
                        enabled: !access.client.busy
                        onClicked: { access.page = 1; access.refresh() }
                    }
                }
                Caption { visible: access.client.accounts.length === 0 && !access.client.busy; text: "No matching accounts." }
                RowLayout {
                    visible: access.client.accounts.length > 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    spacing: 8
                    Caption { text: "Account" }
                    Label { Layout.preferredWidth: 88; text: "Role"; color: colors.overviewMuted }
                    Label { Layout.preferredWidth: 90; text: "Status"; color: colors.overviewMuted }
                }
                ListView {
                    id: register
                    readonly property int rowHeight: 50
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(count * rowHeight + Math.max(0, count - 1) * spacing, 277)
                    model: access.client.accounts
                    spacing: 2
                    clip: true
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        required property var modelData
                        objectName: "connectedAccountRow_" + modelData.id
                        width: register.width
                        height: register.rowHeight
                        highlighted: access.selectedId === modelData.id && !access.creating
                        enabled: !access.client.busy
                        onClicked: access.select(modelData)
                        Accessible.name: modelData.displayName + ", " + modelData.email
                        background: Rectangle {
                            radius: colors.controlRadius
                            color: parent.highlighted || parent.hovered ? colors.overviewHover : colors.surface
                            border.color: parent.visualFocus || parent.highlighted ? colors.overviewInk : colors.overviewRule
                        }
                        contentItem: RowLayout {
                            spacing: 8
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 2
                                Label { Layout.fillWidth: true; text: modelData.displayName; elide: Text.ElideRight; font.weight: Font.DemiBold }
                                Label { Layout.fillWidth: true; text: modelData.email; elide: Text.ElideRight; color: colors.overviewMuted }
                            }
                            Label { Layout.preferredWidth: 88; text: access.roleLabels[access.roles.indexOf(modelData.role)] || "" }
                            Label {
                                Layout.preferredWidth: 90
                                color: colors.overviewMuted
                                text: !modelData.enabled ? "Inactive" : modelData.provisioned ? "Active" : "Setup required"
                            }
                        }
                    }
                }
                RowLayout {
                    visible: access.page > 1 || access.client.moreAccounts
                    StudioButton { text: "Previous"; enabled: !access.client.busy && access.page > 1; onClicked: { --access.page; access.refresh() } }
                    Caption { text: "Page " + access.page }
                    StudioButton { text: "Next"; enabled: !access.client.busy && access.client.moreAccounts; onClicked: { ++access.page; access.refresh() } }
                }
            }
        }

        Panel {
            visible: access.administrator && access.creating
            Layout.preferredWidth: 305
            contentItem: ColumnLayout {
                spacing: 8
                Heading { text: "New account" }
                AccessibleTextField { id: newName; Layout.fillWidth: true; fieldPurpose: "Full name"; placeholderText: "Full name"; maximumLength: 100 }
                AccessibleTextField { id: newEmail; Layout.fillWidth: true; fieldPurpose: "Email address"; placeholderText: "Email address"; maximumLength: 254 }
                StudioComboBox { id: newRole; Layout.fillWidth: true; Accessible.name: "Role"; model: access.roleLabels }
                StudioButton {
                    objectName: "connectedCreateAccount"
                    text: "Create account"
                    primaryCommand: true
                    enabled: !access.client.busy && newName.text.trim().length >= 2 && newEmail.text.includes("@")
                    onClicked: access.client.createAccount(newName.text, newEmail.text, access.roles[newRole.currentIndex])
                }
            }
        }

        Panel {
            visible: !access.administrator || (!access.creating && !!access.selected)
            Layout.preferredWidth: 305
            contentItem: ColumnLayout {
                spacing: 8
                Heading { visible: access.administrator; text: access.selected?.displayName || "" }
                Caption { visible: access.administrator; text: (access.selected?.email || "") + (access.selected?.currentAccount ? " · Your account" : "") }
                Caption { visible: access.administrator && !access.selected?.currentAccount; text: "Full name" }
                AccessibleTextField {
                    id: editName
                    objectName: "connectedEditAccountName"
                    Layout.fillWidth: true
                    visible: access.administrator && !access.selected?.currentAccount
                    enabled: !access.client.busy
                    fieldPurpose: "Full name"
                    maximumLength: 100
                }
                StudioComboBox {
                    id: role
                    Layout.fillWidth: true
                    visible: access.administrator && !access.selected?.currentAccount
                    enabled: !access.client.busy
                    Accessible.name: "Role"
                    model: access.roleLabels
                }
                CheckBox {
                    id: enabledAccount
                    visible: access.administrator && !access.selected?.currentAccount
                    enabled: !access.client.busy
                    text: "Account active"
                }
                StudioButton {
                    objectName: "connectedSaveManagedAccount"
                    visible: access.administrator && !access.selected?.currentAccount
                    enabled: !access.client.busy && !!access.selected && !access.selected.currentAccount
                        && editName.text.trim().length >= 2 && (editName.text.trim() !== access.selectedName
                            || access.roles[role.currentIndex] !== access.selected.role || enabledAccount.checked !== access.selected.enabled)
                    text: "Save account"
                    onClicked: access.client.changeAccount(access.selectedId, editName.text, access.roles[role.currentIndex], enabledAccount.checked)
                }
                Caption { visible: access.administrator && !!access.selected?.currentAccount; text: "Administrator · Active" }
                StudioButton {
                    visible: access.administrator
                    enabled: !access.client.busy && !!access.selected?.enabled
                    text: access.selected?.provisioned ? "Reset password" : "Issue setup link"
                    onClicked: access.confirmAction("reset", "")
                }
                Heading { text: "Active sessions" }
                Caption { visible: access.client.accountSessions.length === 0 && !access.client.busy; text: "No active sessions." }
                Repeater {
                    model: access.client.accountSessions
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Caption {
                            text: (modelData.channel === "desktop" ? "Windows" : "Web browser") + (modelData.current ? " · This session" : "")
                                + "\nExpires " + Qt.formatDateTime(new Date(modelData.expiresAt), "d MMM yyyy, HH:mm")
                        }
                        StudioButton {
                            visible: !modelData.current
                            enabled: !access.client.busy
                            text: "End session"
                            onClicked: access.confirmAction("end", modelData.id)
                        }
                    }
                }
                StudioButton {
                    visible: access.hasOtherSessions
                    enabled: !access.client.busy
                    text: access.client.accountSessions.some(session => session.current) ? "End other sessions" : "End all sessions"
                    onClicked: access.confirmAction("end", "")
                }
                Caption {
                    Layout.fillWidth: true
                    visible: access.administrator && !access.selected?.currentAccount && !!access.selected?.hasBookings
                    text: "This account has rental records. Set it to Inactive to remove access and keep its history."
                }
                DangerButton {
                    objectName: "connectedDeleteAccount"
                    quiet: true
                    visible: access.canDelete
                    enabled: !access.client.busy
                    text: "Delete account"
                    onClicked: access.confirmAction("delete", "")
                }
            }
        }
    }

    Connections {
        target: access.client
        function onChanged() {
            if (!access.client.signedIn) {
                access.selectedId = ""
                access.creating = false
                access.page = 1
                search.clear()
            }
        }
        function onAccessKeyIssued(email, accessKey, needsSignIn, recovery) {
            if (access.creating) {
                newName.clear()
                newEmail.clear()
                access.creating = false
            }
        }
    }
    ConfirmActionDialog {
        id: confirmation
        parent: Overlay.overlay
        anchors.centerIn: parent
        cobaltStyle: true
        acceptName: access.pendingAction === "delete" ? "connectedConfirmDeleteAccount" : ""
        acceptText: access.pendingAction === "delete" ? "Delete account" : "Confirm"
        title: access.pendingAction === "reset" ? "Issue a password link"
            : access.pendingAction === "delete" ? "Delete " + access.selectedName + "?" : "End access"
        question: access.pendingAction === "reset" ? "The link expires in 30 minutes. Sessions end when the account holder saves the new password."
            : access.pendingAction === "delete" ? "This permanently removes the account and ends its active sessions."
            : "Affected devices will need to sign in again."
        canAccept: !access.client.busy && access.client.signedIn
            && (access.pendingAction !== "delete" || (access.canDelete && access.accountId === access.pendingAccount))
        fallbackFocusTo: search
        onConfirmed: {
            if (access.pendingAction === "reset" && access.selected) access.client.resetAccountKey(access.selectedId, access.selected.email)
            else if (access.pendingAction === "delete") access.client.deleteAccount(access.pendingAccount)
            else access.client.endAccountSessions(access.accountId, access.pendingSession)
        }
    }
}
