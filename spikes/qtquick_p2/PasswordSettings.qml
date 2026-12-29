import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "password-policy.mjs" as PasswordPolicy

ScrollView {
    id: settings
    required property var client
    readonly property string savedDisplayName: client.displayName
    property var displayNameDraft
    onSavedDisplayNameChanged: {
        if (!client.signedIn || displayNameDraft?.trim() === savedDisplayName)
            displayNameDraft = undefined
    }
    readonly property int newPasswordLength: PasswordPolicy.passwordLength(password.text)
    readonly property int strength: PasswordPolicy.passwordStrength(password.text)
    readonly property color strengthColor: [colors.overviewMuted, colors.cobaltDanger, colors.warningInk, colors.cobaltSuccess][strength]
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
            text: settings.displayNameDraft ?? settings.savedDisplayName
            onTextEdited: settings.displayNameDraft = text === settings.savedDisplayName ? undefined : text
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
            objectName: "connectedCurrentCredential"
            Layout.fillWidth: true
            purpose: settings.client.accountSettings.hasPassword ? "Current password" : "Existing access key"
            enabled: !settings.client.busy
        }
        Label { text: "New password"; color: colors.overviewInk }
        SecretEntry {
            id: password
            objectName: "connectedNewPassword"
            Layout.fillWidth: true
            purpose: "New password"
            enabled: !settings.client.busy
        }
        RowLayout {
            Layout.preferredWidth: 240
            spacing: 4
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: index < settings.strength ? settings.strengthColor : colors.overviewRule
                    Accessible.ignored: true
                }
            }
        }
        Label {
            objectName: "connectedPasswordStrength"
            Layout.fillWidth: true
            color: settings.strengthColor
            text: settings.strength ? "Password strength: " + ["", "Weak", "Medium", "Strong"][settings.strength]
                : "Use at least " + PasswordPolicy.minimumPasswordLength + " characters."
        }
        Label { text: "Confirm new password"; color: colors.overviewInk }
        SecretEntry {
            id: confirmation
            objectName: "connectedConfirmPassword"
            Layout.fillWidth: true
            purpose: "Confirm new password"
            enabled: !settings.client.busy
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: colors.overviewMuted
            text: (settings.client.accountSettings.hasPassword ? "Leave both new password fields blank to change only your email. " : "")
                + "Saving a change ends your existing sessions."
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
                && ((settings.newPasswordLength >= PasswordPolicy.minimumPasswordLength
                    && settings.newPasswordLength <= PasswordPolicy.maximumPasswordLength)
                    || (settings.client.accountSettings.hasPassword && settings.newPasswordLength === 0))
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
