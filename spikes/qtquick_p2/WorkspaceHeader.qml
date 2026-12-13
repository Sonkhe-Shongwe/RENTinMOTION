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
        id: pageTitle
        objectName: "workspacePageHeading"
        Layout.fillWidth: !headerAccent.visible
        Layout.minimumWidth: 0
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

    Item {
        id: headerAccent
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 18
        visible: workspaceHeader.activeWorkspace === 0 &&
            workspaceHeader.width - pageTitle.implicitWidth - sessionBadge.implicitWidth > 145
        opacity: visible ? 1 : 0
        Accessible.ignored: true
        Behavior on opacity {
            enabled: !motionPolicy.reducedMotion
            NumberAnimation { duration: workspaceHeader.tokens.shellWorkspaceMotionMs; easing.type: Easing.OutCubic }
        }

        Item {
            anchors.centerIn: parent
            width: Math.min(parent.width - 26, 340)
            height: parent.height
            Rectangle {
                anchors.left: parent.left
                anchors.right: slashes.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                height: 1
                color: workspaceHeader.tokens.overviewRule
            }
            Row {
                id: slashes
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: ["#ACAFA1", "#BCBCAF", "#CDCBBD"]
                    Rectangle {
                        required property string modelData
                        width: 2
                        height: 11
                        radius: 1
                        rotation: 29
                        color: modelData
                    }
                }
            }
            Rectangle {
                anchors.left: slashes.right
                anchors.right: parent.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                height: 1
                color: workspaceHeader.tokens.overviewRule
            }
        }
    }

    Rectangle {
        id: sessionBadge
        implicitWidth: sessionModeNotice.implicitWidth + 24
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
