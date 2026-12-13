import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Read-only shell heading and session disclosure.
RowLayout {
    id: workspaceHeader
    required property QtObject tokens
    required property int activeWorkspace
    required property int viewportHeight
    required property bool sqlLab
    required property bool showcaseMode
    property bool primarySqliteMode: false
    property bool livePreview: false
    required property bool persistentMode
    required property int vehicleCount
    required property color inkColor
    Layout.fillWidth: true
    spacing: 12
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 3
        Label {
            visible: !workspaceHeader.sqlLab
            text: "RENTINMOTION  /  OPERATIONS"
            color: workspaceHeader.tokens.cobaltAccent
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 1.6
            Accessible.ignored: true
        }
        Label {
            objectName: "workspacePageHeading"
            text: workspaceHeader.activeWorkspace === 0 ? "Fleet overview" :
                  workspaceHeader.activeWorkspace === 1 ? "Vehicle collection" :
                  workspaceHeader.activeWorkspace === 2 ? "Rentals" : "SQLite Lab"
            textFormat: Text.StyledText
            Accessible.name: text
            font.pixelSize: workspaceHeader.sqlLab
                ? workspaceHeader.tokens.pageHeadingSizeCompact
                : (workspaceHeader.viewportHeight < 800 ? 28 : 34)
            font.weight: Font.DemiBold
            // Existing system font, with a tighter editorial display rhythm.
            font.letterSpacing: -0.5
            font.family: workspaceHeader.tokens.shellFontFamily
            color: workspaceHeader.tokens.pageHeading
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Label {
            objectName: "workspacePageSubtitle"
            text: workspaceHeader.activeWorkspace === 0
                ? "Fleet availability, active contracts and operational priorities"
                : workspaceHeader.activeWorkspace === 1
                ? "Search, review and manage vehicles and availability"
                : workspaceHeader.activeWorkspace === 2
                ? "Review rental contracts, return dates and history"
                : "Isolated database workspace"
            color: workspaceHeader.tokens.secondaryText
            font.family: workspaceHeader.tokens.shellFontFamily
            font.pixelSize: 13
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }
    Rectangle {
        Layout.alignment: Qt.AlignTop
        Layout.preferredHeight: 34
        Layout.preferredWidth: sessionModeNotice.implicitWidth + 22
        radius: 6
        color: workspaceHeader.livePreview ? workspaceHeader.tokens.cobaltAccent : workspaceHeader.tokens.quietSurface
        border.width: 1
        border.color: workspaceHeader.livePreview ? workspaceHeader.tokens.cobaltAccent : workspaceHeader.tokens.border
        Label {
            id: sessionModeNotice
            objectName: "sessionModeNotice"
            anchors.centerIn: parent
            text: workspaceHeader.sqlLab ? "SQLITE LAB · ISOLATED"
                  : workspaceHeader.primarySqliteMode ? "SQLITE · LOCAL RECORDS SAVED"
                  : workspaceHeader.livePreview ? "LIVE REVIEW · " + workspaceHeader.vehicleCount + " VEHICLES · RESETS ON EXIT"
                  : workspaceHeader.showcaseMode ? workspaceHeader.vehicleCount + " VEHICLES · RESETS ON EXIT"
                  : workspaceHeader.persistentMode ? "BOOKINGS SAVED"
                  : "RESETS ON EXIT"
            color: workspaceHeader.livePreview ? "#FFFFFF" : workspaceHeader.inkColor
            font.pixelSize: 11
            font.weight: Font.DemiBold
            Accessible.name: text
        }
    }
}
