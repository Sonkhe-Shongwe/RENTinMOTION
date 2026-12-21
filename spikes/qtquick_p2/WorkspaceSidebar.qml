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
    function navigationItem(workspace) {
        return navigationRepeater.itemAt(workspace === 4 && !sqlLab ? 3 : workspace)
    }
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
        GradientStop { position: 0; color: "#111113" }
        GradientStop { position: 0.43; color: appSidebar.tokens.shell }
        GradientStop { position: 0.78; color: "#101012" }
        GradientStop { position: 1; color: "#18181B" }
    }
    border.width: 1
    border.color: appSidebar.tokens.shellBorder
    clip: true
    GridLayout {
        anchors.fill: parent
        anchors.margins: appSidebar.horizontalNavigation ? 8 : 14
        columns: appSidebar.horizontalNavigation ? 10 : 1
        rowSpacing: appSidebar.horizontalNavigation ? 8 : 5
        columnSpacing: 8
        Item {
            id: brandDeck
            objectName: "editorialBrandMark"
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 228 - 130 * appSidebar.shellProgress : -1
            Layout.preferredHeight: appSidebar.horizontalNavigation ? 44 : 120 - 24 * appSidebar.shellProgress
            Layout.bottomMargin: appSidebar.horizontalNavigation ? 0 : 10
            clip: true
            Image {
                objectName: "productionBrandLockup"
                source: appSidebar.horizontalNavigation ? "qrc:/rim-brand/lockup-sidebar.svg"
                                                       : "qrc:/rim-brand/stacked-sidebar.svg"
                width: appSidebar.horizontalNavigation ? Math.min(168, Math.max(1, parent.width - 60)) : Math.min(148, appSidebar.expandedWidth - 56)
                height: width * (appSidebar.horizontalNavigation ? 110 / 824 : 292 / 660)
                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                x: appSidebar.horizontalNavigation ? 8 : (parent.width - width) / 2
                y: appSidebar.horizontalNavigation ? (parent.height - height) / 2 : 45
                visible: opacity > 0
                opacity: Math.max(0, 1 - 2 * appSidebar.shellProgress)
                fillMode: Image.PreserveAspectFit
                Accessible.role: Accessible.Graphic
                Accessible.name: "RENTinMOTION"
            }

            Image {
                objectName: "productionBrandSymbol"
                source: "qrc:/rim-brand/symbol-dark.svg"
                width: appSidebar.horizontalNavigation ? 42 : 46
                height: width * 200 / 360
                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                x: appSidebar.horizontalNavigation ? 8 : (parent.width - width) / 2
                y: appSidebar.horizontalNavigation ? (parent.height - height) / 2 : 12
                visible: opacity > 0
                opacity: Math.max(0, 2 * appSidebar.shellProgress - 1)
                fillMode: Image.PreserveAspectFit
                Accessible.role: Accessible.Graphic
                Accessible.name: "RENTinMOTION"
            }

            Rectangle {
                visible: !appSidebar.horizontalNavigation
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: appSidebar.tokens.shellBorder
            }

            Button {
                id: sidebarToggle
                objectName: "sidebarToggleButton"
                text: appSidebar.shellCollapsed ? "Expand sidebar" : "Collapse sidebar"
                width: 44
                height: 44
                x: Math.round((parent.width - width) * (appSidebar.horizontalNavigation
                    ? 1 : 1 - appSidebar.shellProgress * 0.5))
                y: appSidebar.horizontalNavigation ? 0 : Math.round(45 * appSidebar.shellProgress)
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
                    radius: appSidebar.tokens.controlRadius
                    color: sidebarToggle.down ? appSidebar.tokens.navPressed :
                           sidebarToggle.hovered || sidebarToggle.visualFocus ? appSidebar.tokens.navHover : "transparent"
                    border.width: sidebarToggle.visualFocus ? 2 : 1
                    border.color: sidebarToggle.visualFocus ? appSidebar.tokens.navFocus : appSidebar.tokens.shellBorder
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
                            appSidebar.tokens.shellText : appSidebar.tokens.shellMuted
                        border.width: 1
                        Rectangle {
                            x: Math.round(5 + 4 * appSidebar.shellProgress)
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
            Layout.bottomMargin: appSidebar.horizontalNavigation ? 0 : 14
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
                       ["Overview", "Fleet", "Rentals", "SQLite Lab", "Analytics"] :
                       ["Overview", "Fleet", "Rentals", "Analytics"]
            delegate: WorkspaceNavButton {
                readonly property int destination: modelData === "Analytics" ? 4 : index
                sidebarCollapsed: appSidebar.shellCollapsed
                collapseProgress: appSidebar.shellProgress
                horizontalNavigation: appSidebar.horizontalNavigation
                currentWorkspace: appSidebar.activeWorkspace === destination
                workspaceItems: navigationRepeater
                onClicked: appSidebar.workspaceRequested(destination)
                onEnterContent: appSidebar.enterContentRequested(destination)
            }
        }
        Button {
            id: searchLink
            objectName: "sidebarSearchVehicles"
            visible: !appSidebar.horizontalNavigation
            Layout.fillWidth: true
            Layout.minimumHeight: 44
            Layout.topMargin: 11
            text: "Search vehicles"
            activeFocusOnTab: true
            hoverEnabled: true
            padding: 0
            Accessible.description: "Open the vehicle collection and focus search. Shortcut Control F."
            ToolTip.visible: appSidebar.shellCollapsed && (hovered || visualFocus)
            ToolTip.text: text
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            background: Rectangle {
                radius: appSidebar.tokens.controlRadius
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
            contentItem: Item {
                SidebarGlyph {
                    kind: "search"
                    glyphColor: searchLink.hovered ? appSidebar.tokens.shellText : appSidebar.tokens.shellMuted
                    width: 22
                    height: 22
                    x: 10 + ((parent.width - width) / 2 - 10) * appSidebar.shellProgress
                    anchors.verticalCenter: parent.verticalCenter
                    Accessible.ignored: true
                }
                Label {
                    anchors.left: parent.left
                    anchors.leftMargin: 46
                    anchors.right: searchKey.visible ? searchKey.left : parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: opacity > 0
                    opacity: Math.max(0, 1 - 1.6 * appSidebar.shellProgress)
                    text: searchLink.text
                    color: appSidebar.tokens.shellMuted
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    Accessible.ignored: true
                }
                Label {
                    id: searchKey
                    anchors.right: parent.right
                    anchors.rightMargin: 7
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchLink.width >= 143 && appSidebar.shellProgress < 0.3
                    text: "Ctrl F"
                    color: appSidebar.tokens.shellMuted
                    font.pixelSize: 10
                    leftPadding: 5
                    rightPadding: 5
                    topPadding: 3
                    bottomPadding: 3
                    Accessible.ignored: true
                    background: Rectangle {
                        radius: 4
                        color: appSidebar.tokens.navHover
                        border.color: appSidebar.tokens.shellSelectedBorder
                    }
                }
            }
            onClicked: appSidebar.searchRequested()
        }
        Item {
            id: railSpacer
            Layout.fillHeight: !appSidebar.horizontalNavigation
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.minimumWidth: 0
            visible: !appSidebar.horizontalNavigation
            Canvas {
                objectName: "editorialSidebarWave"
                anchors.centerIn: parent
                width: parent.width
                height: Math.min(146, parent.height)
                opacity: Math.max(0, 1 - 2 * appSidebar.shellProgress)
                visible: parent.height >= 54 && opacity > 0
                Accessible.ignored: true
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    const w = width
                    const h = height
                    ctx.clearRect(0, 0, w, h)
                    const light = ctx.createLinearGradient(0, 0, w, 0)
                    light.addColorStop(0, "rgba(100,100,106,0.06)")
                    light.addColorStop(0.48, "rgba(100,100,106,0.42)")
                    light.addColorStop(1, "rgba(100,100,106,0.08)")
                    ctx.lineWidth = 0.75
                    ctx.strokeStyle = light
                    for (const offset of [0, 9, 20]) {
                        ctx.beginPath()
                        ctx.moveTo(0, h * 0.77 + offset * 0.35)
                        ctx.bezierCurveTo(w * 0.38, h * 0.76, w * 0.55,
                                         h * 0.33 + offset, w, h * 0.25 + offset)
                        ctx.stroke()
                    }
                }
            }
        }
        Rectangle {
            id: utilityDeck
            visible: appSidebar.shellProgress < 0.62
            opacity: Math.max(0, 1 - 1.58 * appSidebar.shellProgress)
            Layout.fillWidth: !appSidebar.horizontalNavigation
            Layout.preferredWidth: appSidebar.horizontalNavigation ? 294 : -1
            implicitHeight: utilityContent.implicitHeight + 2 * utilityContent.inset
            radius: 9
            color: appSidebar.horizontalNavigation ? "transparent" : "#19191D"
            border.width: appSidebar.horizontalNavigation ? 0 : 1
            border.color: appSidebar.tokens.shellBorder

            GridLayout {
                id: utilityContent
                readonly property int inset: appSidebar.horizontalNavigation ? 0 : 12
                anchors.fill: parent
                anchors.margins: inset
                columns: appSidebar.horizontalNavigation ? 2 : 1
                rowSpacing: 9
                columnSpacing: 10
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
                    Layout.fillWidth: !appSidebar.horizontalNavigation
                    Layout.preferredWidth: appSidebar.horizontalNavigation ? 100 : -1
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
                        font.weight: Font.DemiBold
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
                            font.features: appSidebar.tokens.numericFeatures
                            font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 30 : 34
                            font.weight: Font.DemiBold
                            color: appSidebar.tokens.shellText
                            Accessible.ignored: true
                        }
                        Label {
                            text: ":"
                            font.family: appSidebar.tokens.shellFontFamily
                            font.features: appSidebar.tokens.numericFeatures
                            font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 28 : 32
                            font.weight: Font.Medium
                            color: appSidebar.tokens.shellMuted
                            Accessible.ignored: true
                        }
                        Label {
                            objectName: "editorialSidebarClockMinute"
                            text: Qt.formatTime(editorialClock.displayNow, "mm")
                            font.family: appSidebar.tokens.shellFontFamily
                            font.features: appSidebar.tokens.numericFeatures
                            font.pixelSize: appSidebar.horizontalNavigation ? 20 : appSidebar.viewportHeight < 760 ? 30 : 34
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
                    visible: !appSidebar.horizontalNavigation
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: appSidebar.tokens.shellBorder
                }
                RowLayout {
                    Layout.fillWidth: !appSidebar.horizontalNavigation
                    Layout.preferredWidth: appSidebar.horizontalNavigation ? 184 : -1
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 7
                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: 5
                        implicitWidth: 5
                        implicitHeight: 5
                        radius: 2.5
                        color: appSidebar.tokens.shellMuted
                    }
                    Label {
                    objectName: "sessionModeSidebar"
                    Layout.fillWidth: true
                    text: appSidebar.sqlLab
                          ? "SQLite Lab\nIsolated workspace"
                          : appSidebar.primarySqliteMode
                          ? "Fictional records\nChanges saved on this device"
                          : appSidebar.showcaseMode
                          ? "Fictional fleet \u00b7 " + appSidebar.vehicleCount + " vehicles\nChanges reset when you close"
                          : appSidebar.persistentMode
                          ? "Fictional records\nBookings saved on this device"
                          : "Fictional records\nChanges reset when you close"
                    color: appSidebar.tokens.shellMuted
                    font.pixelSize: 11
                    font.family: appSidebar.tokens.shellFontFamily
                    wrapMode: Text.WordWrap
                    Accessible.name: text
                    }
                }
            }
        }
    }
}
