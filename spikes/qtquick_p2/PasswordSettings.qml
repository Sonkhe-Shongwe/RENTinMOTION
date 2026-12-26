import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: settings
    required property var client
    readonly property string savedDisplayName: client.displayName
    clip: true
    contentWidth: availableWidth
    DesignTokens { id: colors }

    component Heading: Label {
        Layout.fillWidth: true
        font.pixelSize: 17
        font.weight: Font.DemiBold
        color: colors.overviewInk
        Accessible.role: Accessible.Heading
    }

    ColumnLayout {
        width: Math.min(540, settings.availableWidth)
        spacing: 8
        Heading { text: "Profile" }
        Label { text: "Display name"; color: colors.overviewInk }
        AccessibleTextField {
            id: displayName
            objectName: "connectedDisplayName"
            Layout.fillWidth: true
            fieldPurpose: "Display name"
            maximumLength: 100
            enabled: !settings.client.busy
            text: settings.savedDisplayName
            onAccepted: if (saveName.enabled) saveName.clicked()
        }
        StudioButton {
            id: saveName
            objectName: "connectedSaveDisplayName"
            primaryCommand: true
            text: "Save display name"
            enabled: !settings.client.busy && displayName.text.trim().length >= 2
                && displayName.text.trim() !== settings.savedDisplayName
            onClicked: settings.client.saveDisplayName(displayName.text)
        }
        Heading { Layout.topMargin: 12; text: "Sign-in details" }
        Label { text: "Email address"; color: colors.overviewInk }
        AccessibleTextField {
            id: email
            Layout.fillWidth: true
            fieldPurpose: "Email address"
            maximumLength: 254
            enabled: !settings.client.busy
            text: settings.client.accountSettings.email || ""
        }
        Label { text: current.purpose; color: colors.overviewInk }
        SecretEntry {
            id: current
            Layout.fillWidth: true
            purpose: settings.client.accountSettings.hasPassword ? "Current password" : "Existing access key"
            enabled: !settings.client.busy
        }
        Label { text: "New password"; color: colors.overviewInk }
        SecretEntry {
            id: password
            Layout.fillWidth: true
            purpose: "New password"
            enabled: !settings.client.busy
        }
        Label { text: "Confirm new password"; color: colors.overviewInk }
        SecretEntry {
            id: confirmation
            Layout.fillWidth: true
            purpose: "Confirm new password"
            enabled: !settings.client.busy
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: colors.overviewMuted
            text: (settings.client.accountSettings.hasPassword ? "Leave both new password fields blank to change only your email. " : "")
                + "Use at least 15 characters. Saving a change ends your existing sessions."
        }
        Label {
            visible: password.text !== confirmation.text && confirmation.text.length > 0
            text: "The two passwords must match."
            color: colors.cobaltDanger
        }
        StudioButton {
            objectName: "connectedSaveCredentials"
            primaryCommand: true
            text: "Save sign-in details"
            enabled: !settings.client.busy && !!settings.client.accountSettings.email && email.text.includes("@")
                && current.text.length > 0 && password.text === confirmation.text
                && (password.text.length >= 15 || (settings.client.accountSettings.hasPassword && password.text.length === 0))
            onClicked: {
                settings.client.saveAccountSettings(email.text, current.text, password.text)
                current.clear()
                password.clear()
                confirmation.clear()
            }
        }
    }
    onVisibleChanged: if (!visible) {
        current.clear()
        password.clear()
        confirmation.clear()
    }
}
