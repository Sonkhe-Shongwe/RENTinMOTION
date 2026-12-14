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
    signal searchRequested()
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
    gradient: Gradient {
        orientation: appSidebar.horizontalNavigation ? Gradient.Horizontal : Gradient.Vertical
        GradientStop { position: 0; color: "#0D0F13" }
        GradientStop { position: 0.32; color: appSidebar.tokens.shell }
        GradientStop { position: 0.72; color: "#101012" }
        GradientStop { position: 1; color: "#161618" }
    }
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
        height: 1
        color: appSidebar.tokens.shellBorder
        Accessible.ignored: true
    }
    Canvas {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 36
        height: 112
        visible: !appSidebar.horizontalNavigation && appSidebar.viewportHeight >= 700
        opacity: Math.max(0, 1 - appSidebar.shellProgress * 2)
        Accessible.ignored: true
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const w = width
            const light = ctx.createLinearGradient(0, 0, w, 0)
            light.addColorStop(0, "rgba(83,83,93,0)")
            light.addColorStop(0.64, "rgba(83,83,93,0.31)")
            light.addColorStop(1, "rgba(83,83,93,0.08)")
            ctx.lineWidth = 0.75
            ctx.strokeStyle = light
            for (let offset of [0, 10, 25]) {
                ctx.beginPath()
                ctx.moveTo(0, 88 + offset * 0.35)
                ctx.bezierCurveTo(w * 0.44, 84, w * 0.54, 35 + offset, w, 27 + offset)
                ctx.stroke()
            }
        }
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: appSidebar.horizontalNavigation ? 8 : 14
        columns: appSidebar.horizontalNavigation ? 10 : 1
        rowSpacing: 8
        columnSpacing: 8
        Item {
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 188 - 144 * appSidebar.shellProgress : -1
            Layout.preferredHeight: 55 - 11 * appSidebar.shellProgress
            Layout.bottomMargin: appSidebar.horizontalNavigation ? 0 : 9
            clip: true

            Item {
                id: brandViewport
                objectName: "editorialBrandMark"
                width: appSidebar.horizontalNavigation ? 140 : Math.min(148, appSidebar.expandedWidth - 72)
                height: width * 500 / 1340
                anchors.verticalCenter: parent.verticalCenter
                visible: opacity > 0
                opacity: Math.max(0, 1 - 1.65 * appSidebar.shellProgress)
                clip: true
                Accessible.role: Accessible.Graphic
                Accessible.name: "RENTinMOTION, Precision in every mile"
                Image {
                    objectName: "originalBrandArtwork"
                    source: "qrc:/rim-brand/rent_in_motion_precision_in_every_mile.png"
                    width: brandViewport.width * 1448 / 1340
                    height: width * 1086 / 1448
                    x: -width * 54 / 1448
                    y: -height * 265 / 1086
                    fillMode: Image.Stretch
                    smooth: true
                    Accessible.ignored: true
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 4
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#0D0F13" }
                        GradientStop { position: 1; color: "#000D0F13" }
                    }
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 8
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#000D0F13" }
                        GradientStop { position: 1; color: "#0D0F13" }
                    }
                }
            }
            Button {
                id: sidebarToggle
                objectName: "sidebarToggleButton"
                text: appSidebar.shellCollapsed ? "Expand sidebar" : "Collapse sidebar"
                width: 42
                height: 42
                x: Math.round((parent.width - width) * (1 - appSidebar.shellProgress * 0.5))
                anchors.verticalCenter: parent.verticalCenter
                padding: 0
                activeFocusOnTab: true
                hoverEnabled: true
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                ToolTip.visible: hovered || visualFocus
                ToolTip.delay: 580
                ToolTip.text: text
                Accessible.name: text
                Accessible.description: "Toggle navigation labels. Workspace and record selection remain unchanged."
                background: Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 6
                    color: sidebarToggle.down ? appSidebar.tokens.navPressed :
                           sidebarToggle.hovered || sidebarToggle.visualFocus ? appSidebar.tokens.navHover : "transparent"
                    border.width: sidebarToggle.visualFocus ? 2 : 0
                    border.color: appSidebar.tokens.navFocus
                    Behavior on color {
                        enabled: !motionPolicy.reducedMotion
                        ColorAnimation {
                            duration: sidebarToggle.down ? appSidebar.tokens.pressFeedbackMs : appSidebar.tokens.hoverFeedbackMs
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                contentItem: Item {
                    Rectangle {
                        width: 17
                        height: 13
                        anchors.centerIn: parent
                        radius: 3
                        color: "transparent"
                        border.color: sidebarToggle.hovered || sidebarToggle.visualFocus ?
                            appSidebar.tokens.shellText : "#ADAFA6"
                        border.width: 1
                        Rectangle {
                            x: Math.round(5 - 2 * appSidebar.shellProgress)
                            y: 1
                            width: 1
                            height: parent.height - 2
                            color: parent.border.color
                        }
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

        Item {
            visible: appSidebar.horizontalNavigation
            Layout.fillWidth: true
            Layout.minimumWidth: 0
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
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Button {
                id: searchLink
                objectName: "sidebarSearchVehicles"
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                height: 44
                visible: !appSidebar.horizontalNavigation && appSidebar.shellProgress < 0.46 && parent.height >= 69
                opacity: Math.max(0, 1 - 2.15 * appSidebar.shellProgress)
                text: "Search vehicles"
                activeFocusOnTab: true
                hoverEnabled: true
                leftPadding: 10
                rightPadding: 8
                Accessible.description: "Open the vehicle collection and focus search. Shortcut Control F."
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                background: Rectangle {
                    radius: 5
                    color: searchLink.down ? appSidebar.tokens.navPressed :
                           searchLink.hovered ? appSidebar.tokens.navHover : "transparent"
                    border.width: searchLink.visualFocus ? 2 : 0
                    border.color: appSidebar.tokens.navFocus
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 1
                        color: appSidebar.tokens.shellBorder
                        visible: !searchLink.hovered && !searchLink.visualFocus
                    }
                    Behavior on color {
                        enabled: !motionPolicy.reducedMotion
                        ColorAnimation {
                            duration: searchLink.down ? appSidebar.tokens.pressFeedbackMs : appSidebar.tokens.hoverFeedbackMs
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                contentItem: RowLayout {
                    spacing: 7
                    SidebarGlyph {
                        kind: "search"
                        glyphColor: appSidebar.tokens.shellMuted
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        scale: 0.76
                        Accessible.ignored: true
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: searchLink.text
                        color: appSidebar.tokens.shellMuted
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                    Label {
                        visible: searchLink.width >= 150
                        text: "Ctrl F"
                        color: appSidebar.tokens.shellMuted
                        font.family: appSidebar.tokens.overviewMono
                        font.pixelSize: 9
                        leftPadding: 4
                        rightPadding: 4
                        topPadding: 3
                        bottomPadding: 3
                        Accessible.ignored: true
                        background: Rectangle { radius: 3; color: "transparent"; border.color: appSidebar.tokens.shellSelectedBorder }
                    }
                }
                onClicked: appSidebar.searchRequested()
            }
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
                    color: appSidebar.tokens.shellMuted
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
                color: appSidebar.tokens.shellMuted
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
