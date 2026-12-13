import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Presentation only; root owns routing, motion and domain actions.
Rectangle {
    id: appSidebar
    required property QtObject tokens
    required property bool shellCollapsed
    required property real shellProgress
    required property int activeWorkspace
    required property int viewportWidth
    required property int viewportHeight
    required property bool sqlLab
    required property bool showcaseMode
    property bool primarySqliteMode: false
    required property bool persistentMode
    required property int vehicleCount
    required property var returnLookupFocus
    property alias primaryAction: sidebarNewRentalButton
    property alias navigationItems: navigationRepeater
    signal toggleRequested()
    signal newRentalRequested()
    signal workspaceRequested(int index)
    signal enterContentRequested(int index)

    objectName: "appSidebar"
    // Reuse the same native controls as a horizontal bar at full desktop size.
    readonly property bool horizontalNavigation: viewportWidth >= 1430 && viewportHeight >= 800
    Layout.fillWidth: horizontalNavigation
    Layout.fillHeight: !horizontalNavigation
    Layout.preferredHeight: horizontalNavigation ? 76 - 16 * shellProgress : -1
    Layout.minimumHeight: horizontalNavigation ? 60 : 0
    readonly property int expandedWidth: viewportWidth <= 1060
        ? tokens.sidebarCompactWidth : viewportWidth < 1400
        ? tokens.sidebarIntermediateWidth : tokens.sidebarExpandedWidth
    Layout.preferredWidth: horizontalNavigation ? -1 : expandedWidth -
        (expandedWidth - tokens.sidebarCollapsedWidth) * shellProgress
    color: appSidebar.tokens.shell
    border.width: 1
    border.color: appSidebar.tokens.shellBorder
    clip: true
    // Flat graphite footer rule; keep the historical object name for
    // baseline lookup while replacing the old decorative emerald sweeps.
    Rectangle {
        id: editorialSidebarWave
        objectName: "editorialSidebarWave"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 4
        color: appSidebar.tokens.shellFooterWave
        Accessible.ignored: true
    }
    GridLayout {
        anchors.fill: parent
        anchors.margins: appSidebar.horizontalNavigation ? 8 : appSidebar.shellCollapsed ? 12 : 14
        columns: appSidebar.horizontalNavigation ? 12 : 1
        rowSpacing: 8
        columnSpacing: 8
        // Original archived car/three-stripe artwork, provisional identity.
        Item {
            id: brandViewport
            objectName: "editorialBrandMark"
            visible: appSidebar.shellProgress < 0.70
            opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.minimumWidth: 0
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 148 : -1
            Layout.preferredHeight: width * 500 / 1340
            clip: true
            Accessible.role: Accessible.Graphic
            Accessible.name: "RENTinMOTION, Precision in every mile"
            Image {
                objectName: "originalBrandArtwork"
                source: "qrc:/rim-brand/rent_in_motion_precision_in_every_mile.png"
                // Exact 1448x1086 source; frame the lockup without changing bytes.
                width: brandViewport.width * 1448 / 1340
                height: width * 1086 / 1448
                x: -width * 54 / 1448
                y: -height * 265 / 1086
                fillMode: Image.Stretch
                smooth: true
                Accessible.ignored: true
            }
        }
        RowLayout {
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 36 : -1
            Layout.bottomMargin: appSidebar.horizontalNavigation ? 0 : 5
            spacing: 5
            Label {
                visible: !appSidebar.horizontalNavigation && appSidebar.shellProgress < 0.70
                opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: "OPERATIONS STUDIO"
                font.family: appSidebar.tokens.shellFontFamily
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
                elide: Text.ElideRight
                color: appSidebar.tokens.shellMuted
            }
            Button {
                id: sidebarToggle
                objectName: "sidebarToggleButton"
                text: appSidebar.shellCollapsed ? "Expand sidebar" : "Collapse sidebar"
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                // Move alignment only after fading the brand away.
                Layout.alignment: appSidebar.shellProgress >= 0.70 ?
                                  Qt.AlignHCenter : Qt.AlignRight
                activeFocusOnTab: true
                hoverEnabled: true
                ToolTip.visible: hovered
                ToolTip.text: text
                Accessible.name: text
                Accessible.description: "Toggle navigation labels. Workspace and record selection remain unchanged."
                background: Rectangle {
                    radius: appSidebar.tokens.shellControlRadius
                    color: sidebarToggle.hovered ? appSidebar.tokens.shellHover : appSidebar.tokens.shell
                    border.width: sidebarToggle.activeFocus ? 3 : 1
                    border.color: sidebarToggle.activeFocus ? appSidebar.tokens.shellFocus : appSidebar.tokens.shellBorder
                }
                contentItem: Item {
                    SidebarGlyph {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        kind: appSidebar.shellCollapsed ? "expand" : "collapse"
                        glyphColor: appSidebar.tokens.shellText
                    }
                }
                onClicked: appSidebar.toggleRequested()
            }
        }
        PrecisionPrimaryButton {
            id: sidebarNewRentalButton
            objectName: "sidebarNewRentalButton"
            compact: appSidebar.shellCollapsed
            compactProgress: appSidebar.shellProgress
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 152 - 100 * appSidebar.shellProgress : -1
            text: "New rental"
            onClicked: appSidebar.newRentalRequested()
            // UX-DR1: Return lookup Up and the primary action Down
            // remain reversible in the keyboard navigation graph.
            Keys.onPressed: (event) => {
                if (event.modifiers === Qt.NoModifier &&
                        event.key === Qt.Key_Down &&
                        appSidebar.activeWorkspace === 2 &&
                        appSidebar.returnLookupFocus())
                    event.accepted = true
            }
        }
        Label {
            visible: !appSidebar.horizontalNavigation && appSidebar.shellProgress < 0.70
            opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
            text: "WORKSPACES"
            font.pixelSize: 10
            font.family: appSidebar.tokens.shellFontFamily
            font.bold: true
            font.letterSpacing: 1.2
            color: appSidebar.tokens.shellMuted
            Layout.leftMargin: 12
            Layout.bottomMargin: 2
        }
        Repeater {
            id: navigationRepeater
            model: appSidebar.sqlLab ?
                       ["Overview", "Fleet", "Rentals", "SQLite Lab"] :
                       ["Overview", "Fleet", "Rentals"]
            delegate: WorkspaceNavButton {
                sidebarCollapsed: appSidebar.shellCollapsed
                collapseProgress: appSidebar.shellProgress
                horizontalNavigation: appSidebar.horizontalNavigation
                currentWorkspace: appSidebar.activeWorkspace === index
                workspaceItems: navigationRepeater
                onClicked: appSidebar.workspaceRequested(index)
                onEnterContent: appSidebar.enterContentRequested(index)
            }
        }
        Item {
            Layout.fillHeight: !appSidebar.horizontalNavigation
            Layout.fillWidth: appSidebar.horizontalNavigation
            Layout.minimumWidth: 0
        }
        // Local presentation only; C++ owns contractual dates and statuses.
        ColumnLayout {
            id: editorialClock
            objectName: "editorialSidebarClock"
            property date displayNow: new Date()
            // Check the wall clock at the minute boundary rather than
            // one minute after an arbitrary sidebar-open timestamp.
            // Assign only when displayed fields actually change.
            function refreshLocalTime() {
                const now = new Date()
                if (now.getFullYear() !== displayNow.getFullYear() ||
                        now.getMonth() !== displayNow.getMonth() ||
                        now.getDate() !== displayNow.getDate() ||
                        now.getHours() !== displayNow.getHours() ||
                        now.getMinutes() !== displayNow.getMinutes())
                    displayNow = now
            }
            visible: appSidebar.shellProgress < 0.70
            opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 128 : -1
            Layout.leftMargin: appSidebar.horizontalNavigation ? 0 : 11
            Layout.bottomMargin: appSidebar.horizontalNavigation ? 0 : 5
            spacing: 1
            onVisibleChanged: {
                if (visible)
                    displayNow = new Date()
            }
            Timer {
                // A 60s interval drifts by up to 59s relative to the
                // visible clock minute. A 1Hz check changes no data.
                interval: 1000
                repeat: true
                running: !appSidebar.shellCollapsed
                onTriggered: editorialClock.refreshLocalTime()
            }
            Label {
                text: "LOCAL TIME"
                font.family: appSidebar.tokens.shellFontFamily
                font.pixelSize: 9
                font.bold: true
                font.letterSpacing: 1.5
                color: appSidebar.tokens.shellMuted
                Accessible.ignored: true
            }
            RowLayout {
                spacing: 0
                Label {
                    objectName: "editorialSidebarClockHour"
                    text: Qt.formatTime(editorialClock.displayNow, "HH")
                    font.family: appSidebar.tokens.shellFontFamily
                    font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 32 : 36
                    font.weight: Font.DemiBold
                    color: appSidebar.tokens.shellText
                    Accessible.ignored: true
                }
                Label {
                    text: ":"
                    font.family: appSidebar.tokens.shellFontFamily
                    font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 30 : 34
                    font.weight: Font.Medium
                    color: appSidebar.tokens.shellFocus
                    Accessible.ignored: true
                }
                Label {
                    objectName: "editorialSidebarClockMinute"
                    text: Qt.formatTime(editorialClock.displayNow, "mm")
                    font.family: appSidebar.tokens.shellFontFamily
                    font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 32 : 36
                    font.weight: Font.DemiBold
                    color: appSidebar.tokens.shellText
                    Accessible.ignored: true
                }
            }
            Label {
                objectName: "editorialSidebarClockDate"
                text: Qt.formatDate(editorialClock.displayNow, "ddd, d MMM yyyy")
                color: appSidebar.tokens.shellMuted
                font.family: appSidebar.tokens.shellFontFamily
                font.pixelSize: 11
                Accessible.name: "Local time " +
                    Qt.formatTime(editorialClock.displayNow, "HH:mm") +
                    ", " + text
                Accessible.description: "Device local clock. Rental dates and statuses come from C++."
            }
        }
        Rectangle {
            visible: !appSidebar.horizontalNavigation && appSidebar.shellProgress < 0.70
            opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
            Layout.fillWidth: true
            implicitHeight: 1
            color: appSidebar.tokens.shellBorder
        }
        RowLayout {
            visible: appSidebar.shellProgress < 0.70
            opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 184 : -1
            spacing: 8
            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 5
                implicitWidth: 7
                implicitHeight: 7
                radius: 4
                color: appSidebar.tokens.shellFocus
            }
            Label {
            objectName: "sessionModeSidebar"
            Layout.fillWidth: true
            text: appSidebar.sqlLab
                  ? "SQLite Lab\nIsolated workspace"
                  : appSidebar.primarySqliteMode
                  ? "Fictional SQLite workspace\nChanges survive restart"
                  : appSidebar.showcaseMode
                  ? appSidebar.vehicleCount + " vehicles\nChanges reset when you close"
                  : appSidebar.persistentMode
                  ? "Local records\nBookings survive restart"
                  : "Local workspace\nChanges reset when you close"
            color: appSidebar.tokens.shellMuted
            font.pixelSize: 11
            font.family: appSidebar.tokens.shellFontFamily
            wrapMode: Text.WordWrap
            Accessible.name: text
            }
        }
    }
}
