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

        Canvas {
            anchors.centerIn: parent
            width: Math.max(0, Math.min(parent.width - 24, 440))
            height: 32
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const w = width
                const light = ctx.createLinearGradient(0, 0, w, 0)
                light.addColorStop(0, "#00A6A6AC")
                light.addColorStop(0.44, "#B7B7BE")
                light.addColorStop(0.73, "#B7B7BE")
                light.addColorStop(1, "#00A6A6AC")
                ctx.strokeStyle = light
                ctx.lineWidth = 0.85
                ctx.beginPath()
                ctx.moveTo(0, 21.5)
                ctx.bezierCurveTo(w * 0.21, 22, w * 0.27, 23, w * 0.41, 16)
                ctx.bezierCurveTo(w * 0.57, 7, w * 0.67, 6, w, 13)
                ctx.stroke()
                ctx.globalAlpha = 0.56
                ctx.beginPath()
                ctx.moveTo(w * 0.14, 25.5)
                ctx.bezierCurveTo(w * 0.33, 27, w * 0.40, 20, w * 0.54, 15)
                ctx.bezierCurveTo(w * 0.69, 9, w * 0.79, 10, w, 17)
                ctx.stroke()
            }
        }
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
            text: workspaceHeader.sqlLab ? "SQLite Lab · Isolated"
                  : workspaceHeader.primarySqliteMode ? "Local Workspace · Saved on this device"
                  : workspaceHeader.livePreview ? "Fictional preview · Resets on exit"
                  : workspaceHeader.showcaseMode ? "Temporary Evaluation · Resets on exit"
                  : workspaceHeader.persistentMode ? "Bookings saved"
                  : "Temporary Evaluation · Resets on exit"
            color: workspaceHeader.tokens.overviewMuted
            font.pixelSize: 11
            font.weight: Font.Medium
            font.features: workspaceHeader.tokens.numericFeatures
            Accessible.name: text
        }
    }
}
