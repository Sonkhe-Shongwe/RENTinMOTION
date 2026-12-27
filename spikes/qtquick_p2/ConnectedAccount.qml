import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: account
    required property var client
    required property bool administrator
    property bool settingsOpen: false
    signal sessionsRequested()
    spacing: 12
    onVisibleChanged: if (!visible) settingsOpen = false
    DesignTokens { id: colors }

    component AccountAction: ItemDelegate {
        id: action
        property string glyph: "circle-user-round"
        property bool exit: false
        property bool selected: false
        Layout.fillWidth: true
        implicitHeight: 48
        padding: 8
        enabled: !account.client.busy
        Accessible.name: text
        background: Rectangle {
            color: action.selected ? colors.whiteMetal : action.hovered || action.visualFocus ? colors.overviewHover : colors.surface
            border.color: action.visualFocus ? colors.overviewInk : colors.overviewRule
            border.width: action.visualFocus ? 2 : 1
            radius: colors.controlRadius
        }
        contentItem: RowLayout {
            spacing: 8
            Rectangle {
                implicitWidth: 30; implicitHeight: 30
                color: action.exit ? colors.dangerSoft : colors.whiteMetal
                radius: colors.controlRadius
                R2LucideIcon { anchors.centerIn: parent; width: 16; height: 16; tone: "graphite"; iconName: action.glyph }
                Accessible.ignored: true
            }
            Label {
                Layout.fillWidth: true
                text: action.text
                color: action.exit ? colors.cobaltDanger : colors.overviewInk
                font.weight: Font.DemiBold
            }
            Label {
                visible: !action.exit
                text: "›"
                rotation: action.selected ? 90 : 0
                color: colors.overviewMuted
                Accessible.ignored: true
            }
        }
    }

    Frame {
        Layout.fillWidth: true
        Layout.maximumWidth: 920
        padding: 1
        background: Rectangle { color: colors.surface; border.color: colors.overviewRule; radius: colors.panelRadius }
        contentItem: GridLayout {
            id: card
            columns: width < 470 ? 1 : 2
            rowSpacing: 0
            columnSpacing: 0
            Frame {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 310
                padding: 14
                background: Rectangle { color: colors.shell; radius: colors.controlRadius }
                contentItem: RowLayout {
                    spacing: 8
                    ProfileAvatar { tokens: colors; displayName: account.client.displayName }
                    ColumnLayout {
                        Layout.minimumWidth: 0
                        Layout.fillWidth: !identitySignature.visible
                        spacing: 4
                        Label {
                            id: identityName
                            objectName: "connectedAccountIdentity"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: account.client.displayName
                            wrapMode: Text.Wrap
                            color: colors.shellText
                            font.pixelSize: 19
                            font.weight: Font.DemiBold
                            Accessible.role: Accessible.Heading
                        }
                        Label { text: account.administrator ? "Administrator" : "Rental agent"; color: colors.shellMuted }
                    }
                    BrandSignature {
                        id: identitySignature
                        visible: parent.width - identityName.implicitWidth > 135
                    }
                }
            }
            Frame {
                Layout.fillWidth: true
                Layout.preferredWidth: 360
                padding: 12
                background: null
                contentItem: ColumnLayout {
                    spacing: 7
                    AccountAction {
                        objectName: "connectedOpenAccountSettings"
                        text: "Account settings"
                        selected: account.settingsOpen
                        checkable: true
                        checked: selected
                        onClicked: account.settingsOpen = !account.settingsOpen
                    }
                    AccountAction {
                        objectName: "connectedManageSessions"
                        text: "Manage sessions"
                        glyph: "shield-check"
                        onClicked: account.sessionsRequested()
                    }
                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 3; implicitHeight: 1; color: colors.overviewRule }
                    AccountAction {
                        objectName: "connectedAccountSignOut"
                        text: "Sign out"
                        glyph: "log-out"
                        exit: true
                        onClicked: account.client.signOut()
                    }
                }
            }
        }
    }

    PasswordSettings {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: account.settingsOpen
        client: account.client
    }
    Item { Layout.fillHeight: true; visible: !account.settingsOpen }
}
