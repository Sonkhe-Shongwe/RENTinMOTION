import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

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
    spacing: 16

    Label {
        objectName: "workspacePageHeading"
        Layout.fillWidth: true
        text: ["Fleet overview", "Vehicle collection", "Rentals", "SQLite Lab"][workspaceHeader.activeWorkspace] || ""
        font.family: workspaceHeader.tokens.shellFontFamily
        font.pixelSize: workspaceHeader.viewportHeight < 800 ? 42 : 54
        font.weight: Font.DemiBold
        font.letterSpacing: -2.1
        color: workspaceHeader.tokens.overviewInk
        elide: Text.ElideRight
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredHeight: 32
        Layout.preferredWidth: sessionModeNotice.implicitWidth + 24
        radius: 4
        color: "transparent"
        border.width: 1
        border.color: workspaceHeader.tokens.overviewRule

        Label {
            id: sessionModeNotice
            objectName: "sessionModeNotice"
            anchors.centerIn: parent
            text: workspaceHeader.sqlLab ? "SQLite Lab · Isolated"
                  : workspaceHeader.primarySqliteMode ? "SQLite · Local records saved"
                  : workspaceHeader.livePreview ? "Fictional preview · Resets on exit"
                  : workspaceHeader.showcaseMode ? workspaceHeader.vehicleCount + " vehicles · Resets on exit"
                  : workspaceHeader.persistentMode ? "Bookings saved"
                  : "Resets on exit"
            color: workspaceHeader.tokens.overviewMuted
            font.pixelSize: 11
            font.weight: Font.DemiBold
            Accessible.name: text
        }
    }
}
