import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: workspaceHeader
    required property QtObject tokens
    required property int activeWorkspace
    required property int viewportHeight
    required property bool sqlLab
    required property color inkColor

    Layout.fillWidth: true
    spacing: 16

    Label {
        id: pageTitle
        objectName: "workspacePageHeading"
        Layout.fillWidth: !headerAccent.visible
        Layout.minimumWidth: 0
        text: ["Fleet overview", "Vehicle collection", "Rentals", "SQLite Lab", "Rental analytics"][workspaceHeader.activeWorkspace] || ""
        font.family: workspaceHeader.tokens.shellFontFamily
        font.pixelSize: workspaceHeader.activeWorkspace === 0
            ? (workspaceHeader.viewportHeight < 800 ? 42 : 54)
            : (workspaceHeader.viewportHeight < 800 ? 40 : 47)
        font.weight: Font.DemiBold
        font.letterSpacing: -1.45
        color: workspaceHeader.tokens.overviewInk
        elide: Text.ElideRight
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    BrandSignature {
        id: headerAccent
        objectName: "workspaceHeaderSignature"
        visible: workspaceHeader.width - pageTitle.implicitWidth - sessionBadge.implicitWidth > 145
        Layout.leftMargin: 12
        Layout.rightMargin: 12
    }

    Rectangle {
        id: sessionBadge
        implicitWidth: sessionModeNotice.implicitWidth + 24
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredHeight: 32
        Layout.preferredWidth: sessionModeNotice.implicitWidth + 24
        radius: 16
        color: workspaceHeader.tokens.surface
        border.width: 1
        border.color: workspaceHeader.tokens.overviewRule

        Label {
            id: sessionModeNotice
            objectName: "sessionModeNotice"
            anchors.centerIn: parent
            text: workspaceHeader.sqlLab ? "SQLite Lab" : "Local Workspace"
            color: workspaceHeader.tokens.overviewMuted
            font.pixelSize: 11
            font.weight: Font.Medium
            font.features: workspaceHeader.tokens.numericFeatures
            Accessible.name: text
        }
    }
}
