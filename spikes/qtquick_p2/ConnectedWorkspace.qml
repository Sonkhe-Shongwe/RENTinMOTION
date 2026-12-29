import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    title: "RENTinMOTION · Connected Workspace"
    width: 1280
    height: 840
    minimumWidth: 630
    minimumHeight: 540
    visible: true
    color: colors.overviewPaper
    font.family: colors.shellFontFamily
    DesignTokens { id: colors }

    onActiveChanged: if (active) connectedClient.refreshIdentity()
    Timer {
        interval: 30000
        repeat: true
        running: connectedClient.signedIn && window.visible && window.visibility !== Window.Minimized
        onTriggered: connectedClient.refreshIdentity()
    }

    property string section: "bookings"
    property bool openedSession: false
    property int reportPeriod: 30
    readonly property bool administrator: connectedClient.role === "administrator"
    readonly property bool isReport: section === "overview" || section === "analytics"
    readonly property bool fleetMode: section === "fleet"
    readonly property bool accessMode: section === "accounts" || section === "sessions" || section === "my account"
    readonly property bool compactRail: width < 840
    readonly property bool shortRail: height < 620
    readonly property var sectionDetails: ({
        overview: ["Fleet overview", "Manage availability, handovers and rentals that need attention."],
        analytics: ["Rental analytics", "Compare performance across periods and see which vehicles drove it."],
        bookings: ["Bookings", "Manage reservations, check-outs and returns."],
        fleet: ["Fleet", "Review availability, daily rates and listing status."],
        accounts: ["Accounts", "Manage account access, roles and active sessions."],
        sessions: ["Sessions", "Review where your account is signed in."],
        "my account": ["My account", "Manage your display name, email and password."]
    })
    property string fleetId: ""
    property bool fleetWithoutUse: false
    property string fleetIdleVehicle: ""
    property string reportVehicle: ""
    readonly property string scopedVehicle: section === "analytics" ? reportVehicle : ""
    readonly property var contractLengthKeys: ["", "short", "standard", "extended"]
    property string selectedId: ""
    property string pendingAction: ""
    property string pendingId: ""
    readonly property bool showingRegister: connectedClient.signedIn && section === "bookings"
    readonly property bool showingIntelligence: connectedClient.signedIn && isReport && !!connectedClient.report.summary
    readonly property int chartIntervalCount: intelligence.plottedIntervals
    readonly property real chartPlotWidth: intelligence.plotWidth
    readonly property int rankedVehicleCount: intelligence.rankedVehicles
    readonly property string activeBookingFrom: bookingFrom.text
    readonly property string activeBookingThrough: bookingThrough.text
    readonly property string currentFilter: filters[statusFilter.currentIndex] || "all"
    readonly property int visibleBookingCount: connectedClient.bookings.length
    readonly property var selected: connectedClient.bookings.find(row => row.id === selectedId)
        || connectedClient.bookings[0] || null
    readonly property string selectedStatus: selected ? selected.status : ""
    readonly property var filters: ["all", "booked", "usage", "upcoming", "overdue", "pastPickup", "reserved", "active", "returned", "cancelled"]
    readonly property var sortFields: ["pickup", "returnDue", "vehicle", "customer", "value"]
    readonly property var availabilityKeys: ["all", "available", "onRent", "reserved", "outOfService"]
    readonly property var reportedVehicles: connectedClient.report.vehicles || []
    readonly property var fleetRows: visibleFleet()
    readonly property var selectedVehicle: fleetRows.find(row => row.id === fleetId) || fleetRows[0] || null
    readonly property var selectedVehicleInsight: selectedVehicle ? fleetInsight(selectedVehicle.id) : null

    function statusLabel(record) {
        if (record.status === "active") return record.returnDue < connectedClient.civilDate ? "Overdue" : "On rent"
        return { reserved: "Reserved", returned: "Returned", cancelled: "Cancelled" }[record.status] || record.status
    }

    function displayDate(date) {
        return date ? Qt.formatDate(Date.fromLocaleDateString(Qt.locale("en_ZA"), date, "yyyy-MM-dd"), "d MMM yyyy") : "—"
    }

    function money(cents) {
        return "R " + Number(cents / 100).toLocaleString(Qt.locale("en_GB"), "f", 2)
    }

    function refresh(page) {
        if (!connectedClient.signedIn || connectedClient.busy) return
        if (isReport) connectedClient.loadReport(reportPeriod, scopedVehicle)
        else if (section === "my account") connectedClient.loadAccountSettings()
        else if (accessMode) accountAccess.refresh()
        else if (fleetMode) connectedClient.loadFleet(reportPeriod)
        else connectedClient.queryBookings({q: search.text, status: currentFilter, from: bookingFrom.text, through: bookingThrough.text,
                                              vehicle: vehicleFilter.text, length: contractLengthKeys[lengthFilter.currentIndex], sort: sortFields[bookingSort.currentIndex],
                                              order: orderSort.currentIndex === 0 ? "desc" : "asc"}, page)
    }

    function navigate(view) {
        section = view
        if (!isReport || connectedClient.report.period !== reportPeriod || (connectedClient.report.vehicle || "") !== scopedVehicle) refresh(1)
    }

    function openBookingView(filters) {
        search.text = filters.q || ""
        statusFilter.currentIndex = Math.max(0, window.filters.indexOf(filters.status || "all"))
        bookingFrom.text = filters.from || ""
        bookingThrough.text = filters.through || ""
        vehicleFilter.text = filters.vehicle || ""
        lengthFilter.currentIndex = Math.max(0, contractLengthKeys.indexOf(filters.length || ""))
        selectedId = filters.q || ""
        navigate("bookings")
        search.forceActiveFocus(Qt.OtherFocusReason)
    }

    function openFleetView(vehicle, availability, withoutUse) {
        fleetId = vehicle
        fleetWithoutUse = withoutUse
        fleetIdleVehicle = withoutUse ? vehicle : ""
        fleetSearch.clear()
        fleetKind.currentIndex = 0
        fleetAvailability.currentIndex = Math.max(0, availabilityKeys.indexOf(availability))
        navigate("fleet")
        fleetSearch.forceActiveFocus(Qt.OtherFocusReason)
    }

    function fleetInsight(id) {
        return reportedVehicles.find(item => item.id === id) || null
    }

    function availabilityLabel(status) {
        return ({available: "Available", onRent: "On rent", reserved: "Reserved", outOfService: "Out of service"})[status] || "—"
    }

    function visibleFleet() {
        const query = fleetSearch.text.trim().toLowerCase()
        const kind = ["all", "car", "motorcycle"][fleetKind.currentIndex]
        const availability = availabilityKeys[fleetAvailability.currentIndex]
        return connectedClient.vehicles.filter(row => {
            const info = fleetInsight(row.id)
            return (kind === "all" || row.kind === kind)
                && (availability === "all" || info?.availability === availability)
                && (!fleetWithoutUse || (connectedClient.report.idleVehicleIds || []).includes(row.id) && (!fleetIdleVehicle || row.id === fleetIdleVehicle))
                && (!query || (row.make + " " + row.model + " " + row.id).toLowerCase().includes(query))
        }).sort((left, right) => {
            const fallback = (left.make + " " + left.model).localeCompare(right.make + " " + right.model)
            if (fleetSort.currentIndex === 1) return right.dailyRateCents - left.dailyRateCents || fallback
            const key = ["", "", "bookedValueCents", "occupiedDays"][fleetSort.currentIndex]
            return key ? (fleetInsight(right.id)?.[key] || 0) - (fleetInsight(left.id)?.[key] || 0) || fallback : fallback
        })
    }

    function confirm(action) {
        pendingAction = action
        pendingId = selected.id
        confirmation.open()
    }

    component Caption: Label {
        color: colors.overviewMuted
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    component Heading: Label {
        color: colors.overviewInk; font.pixelSize: window.width < 840 ? 29 : 38
        font.weight: Font.DemiBold; font.letterSpacing: -0.8
        Accessible.role: Accessible.Heading
    }
    component Panel: Rectangle {
        radius: colors.panelRadius
        color: colors.surface
        border.color: colors.overviewRule
    }
    component InspectorHeading: Label {
        Layout.fillWidth: true
        padding: 10
        color: colors.shellText
        font.pixelSize: 15
        font.weight: Font.DemiBold
        Accessible.role: Accessible.Heading
        background: Rectangle { radius: colors.controlRadius; color: colors.shell }
    }
    component RailHeading: Label {
        visible: !window.compactRail
        Layout.fillWidth: true
        Layout.leftMargin: 12
        color: colors.shellMuted
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 1.1
        Accessible.role: Accessible.Heading
    }
    component ConnectedNavButton: WorkspaceNavButton {
        objectName: "connectedNav" + modelData
        workspaceLabel: modelData
        sidebarCollapsed: window.compactRail
        workspaceItems: railOrder
        currentWorkspace: window.section === modelData.toLowerCase()
            || (window.administrator && window.section === "sessions" && modelData === "My account")
        enabled: !connectedClient.busy
        onClicked: window.navigate(modelData.toLowerCase())
        onEnterContent: pageHeading.forceActiveFocus(Qt.TabFocusReason)
    }
    QtObject {
        id: railOrder
        readonly property int count: operationalNavigation.count + accessNavigation.count
        function itemAt(index) {
            return index < operationalNavigation.count ? operationalNavigation.itemAt(index)
                : accessNavigation.itemAt(index - operationalNavigation.count)
        }
    }

    header: Rectangle {
        implicitHeight: 56
        color: colors.shell
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            Image {
                source: "qrc:/rim-brand/lockup-sidebar.svg"
                fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: 176
                Layout.preferredHeight: 32
            }
            Item { Layout.fillWidth: true }
            Button {
                visible: connectedClient.signedIn && window.section !== "my account"
                enabled: !connectedClient.busy
                text: "Sign out"
                implicitHeight: 44
                contentItem: Label { text: parent.text; color: colors.shellText; verticalAlignment: Text.AlignVCenter }
                background: Rectangle {
                    radius: colors.controlRadius
                    color: parent.hovered || parent.visualFocus ? colors.navHover : "transparent"
                    border.color: parent.visualFocus ? colors.navFocus : colors.shellBorder
                }
                onClicked: connectedClient.signOut()
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            objectName: "connectedNavigationRail"
            visible: connectedClient.signedIn
            Layout.fillHeight: true
            Layout.preferredWidth: window.compactRail ? 64 : 192
            color: colors.shell
            border.color: colors.shellBorder
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: window.compactRail ? 8 : 14
                spacing: window.shortRail ? 3 : 5
                RailHeading {
                    text: "OPERATIONS"
                    Layout.topMargin: window.shortRail ? 2 : 14
                    Layout.bottomMargin: 6
                }
                Repeater {
                    id: operationalNavigation
                    model: window.administrator ? ["Overview", "Analytics", "Fleet", "Bookings"] : ["Fleet", "Bookings"]
                    ConnectedNavButton {}
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 4
                    implicitHeight: 1
                    color: colors.shellBorder
                }
                RailHeading { text: "ACCOUNT & ACCESS"; Layout.bottomMargin: 4 }
                Repeater {
                    id: accessNavigation
                    model: [window.administrator ? "Accounts" : "Sessions", "My account"]
                    ConnectedNavButton { navigationIndex: operationalNavigation.count + index }
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    BrandSignature {
                        objectName: "connectedSidebarSignature"
                        sidebar: true
                        anchors.centerIn: parent
                        width: parent.width
                        height: Math.min(146, parent.height)
                        visible: !window.compactRail && height >= 54
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: sidebarClock.implicitHeight + (window.compactRail ? 10 : 20)
                    radius: 9
                    color: colors.shellUtility
                    border.color: colors.shellBorder
                    WorkspaceClock {
                        id: sidebarClock
                        tokens: colors
                        compact: window.compactRail
                        timeSize: compact ? 16 : window.height < 680 ? 24 : 30
                        anchors.fill: parent
                        anchors.margins: compact ? 3 : 10
                    }
                }
                Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; implicitHeight: 1; color: colors.shellBorder }
                RowLayout {
                    objectName: "connectedRailIdentity"
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.bottomMargin: 7
                    ProfileAvatar {
                        tokens: colors
                        size: 34
                        displayName: connectedClient.displayName
                        announcesName: window.compactRail
                        Layout.alignment: Qt.AlignHCenter
                    }
                    ColumnLayout {
                        visible: !window.compactRail
                        Layout.fillWidth: true
                        spacing: 2
                        Label { Layout.fillWidth: true; text: connectedClient.displayName; elide: Text.ElideRight; color: colors.shellText; font.weight: Font.DemiBold }
                        Label { text: window.administrator ? "Administrator" : "Rental agent"; color: colors.shellMuted; font.pixelSize: 11 }
                    }
                }
            }
        }

    ColumnLayout {
        id: connectedBody
        Layout.fillHeight: true
        Layout.fillWidth: true
        Layout.margins: window.compactRail ? 16 : 24
        spacing: 12

        GridLayout {
            id: pageHeader
            visible: connectedClient.signedIn
            Layout.fillWidth: true
            columns: pageSignature.visible ? 3 : 2
            rowSpacing: 4
            Heading {
                id: pageHeading
                objectName: "connectedPageHeading"
                Layout.row: 0
                Layout.column: 0
                Layout.fillWidth: !pageSignature.visible
                Layout.minimumWidth: 0
                text: window.sectionDetails[window.section][0]
                elide: Text.ElideRight
            }
            BrandSignature {
                id: pageSignature
                objectName: "connectedHeaderSignature"
                Layout.row: 0
                Layout.column: 1
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                visible: pageHeader.width - pageHeading.implicitWidth - refreshPage.implicitWidth > 100
            }
            Caption {
                Layout.row: 1
                Layout.column: 0
                Layout.columnSpan: pageSignature.visible ? 2 : 1
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: window.sectionDetails[window.section][1]
            }
            StudioButton {
                id: refreshPage
                objectName: "connectedRefreshPage"
                Layout.row: 0
                Layout.column: pageHeader.columns - 1
                Layout.rowSpan: 2
                text: "Refresh"
                enabled: !connectedClient.busy
                onClicked: window.refresh(connectedClient.page)
            }
        }
        Label {
            Layout.fillWidth: true
            visible: connectedClient.signedIn && text.length > 0
            wrapMode: Text.WordWrap
            font.pixelSize: 13
            color: connectedClient.failed ? colors.cobaltDanger : colors.overviewMuted
            text: connectedClient.busy ? "Contacting the service…" : connectedClient.message
            Accessible.name: text
        }
        ScrollView {
            id: signInView
            visible: !connectedClient.signedIn
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth
            contentHeight: signInPanel.y + signInPanel.height + 8

            Panel {
                id: signInPanel
                x: (signInView.availableWidth - width) / 2
                y: 24
                width: Math.min(480, signInView.availableWidth)
                height: signInForm.implicitHeight + 48

                ColumnLayout {
                    id: signInForm
                    property bool showOptions: false
                    property bool legacySignIn: false
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 8

                    function submit() {
                        connectedClient.signIn(serviceOrigin.text, email.text, signInSecret.text, !legacySignIn)
                        signInSecret.clear()
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 4
                        Heading { id: staffHeading; text: "Staff sign-in" }
                        BrandSignature { visible: parent.width - staffHeading.implicitWidth > 100 }
                    }
                    Label { text: "Email address"; color: colors.overviewInk }
                    AccessibleTextField {
                        id: email
                        objectName: "connectedSignInEmail"
                        Layout.fillWidth: true
                        fieldPurpose: "Email address"
                        enabled: !connectedClient.busy
                        maximumLength: 254
                        inputMethodHints: Qt.ImhEmailCharactersOnly
                    }
                    Label { id: signInSecretLabel; text: signInSecret.purpose; color: colors.overviewInk }
                    SecretEntry {
                        id: signInSecret
                        objectName: "connectedSignInSecret"
                        Layout.fillWidth: true
                        visibleLabel: signInSecretLabel
                        purpose: signInForm.legacySignIn ? "Access key" : "Password"
                        maxLength: signInForm.legacySignIn ? 43 : 256
                        enabled: !connectedClient.busy
                        onAccepted: if (submitButton.enabled) signInForm.submit()
                    }
                    StudioButton {
                        id: submitButton
                        objectName: "connectedSubmitSignIn"
                        text: "Sign in"
                        Layout.fillWidth: true
                        primaryCommand: true
                        enabled: !connectedClient.busy && serviceOrigin.text.length > 0 && email.text.length > 0
                            && (signInForm.legacySignIn ? signInSecret.text.length === 43 : signInSecret.text.length > 0)
                        onClicked: signInForm.submit()
                    }
                    Caption {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        color: connectedClient.failed ? colors.cobaltDanger : colors.overviewMuted
                        text: connectedClient.busy ? "Signing in…" : connectedClient.message
                    }
                    Caption {
                        Layout.fillWidth: true
                        text: "Forgot your password? Ask an administrator for a reset link."
                    }
                    StudioButton {
                        text: signInForm.showOptions ? "Hide sign-in options" : "Sign-in options"
                        enabled: !connectedClient.busy
                        onClicked: signInForm.showOptions = !signInForm.showOptions
                    }
                    StudioButton {
                        visible: signInForm.showOptions || signInForm.legacySignIn
                        text: signInForm.legacySignIn ? "Use password" : "Use existing access key"
                        enabled: !connectedClient.busy
                        onClicked: { signInSecret.clear(); signInForm.legacySignIn = !signInForm.legacySignIn }
                    }
                    Label { visible: signInForm.showOptions; text: "Service address"; color: colors.overviewInk }
                    AccessibleTextField {
                        id: serviceOrigin
                        objectName: "connectedServiceOrigin"
                        visible: signInForm.showOptions
                        Layout.fillWidth: true
                        fieldPurpose: "Service address"
                        placeholderText: "https://"
                        text: connectedDefaultOrigin
                        enabled: !connectedClient.busy
                        maximumLength: 260
                    }
                    StudioButton {
                        visible: signInForm.showOptions && serviceOrigin.text !== connectedDefaultOrigin
                        enabled: !connectedClient.busy
                        text: "Use configured address"
                        onClicked: serviceOrigin.text = connectedDefaultOrigin
                    }
                    Caption {
                        Layout.fillWidth: true
                        visible: !signInForm.showOptions && serviceOrigin.text !== connectedDefaultOrigin
                        text: "Custom service: " + serviceOrigin.text
                    }
                }
            }
        }

        OperationsOverview {
            visible: connectedClient.signedIn && window.section === "overview"
            Layout.fillWidth: true
            Layout.fillHeight: true
            report: connectedClient.report.vehicle ? ({}) : connectedClient.report
            busy: connectedClient.busy
            onBookingsRequested: filters => window.openBookingView(filters)
            onFleetRequested: availability => window.openFleetView("", availability, false)
        }
        AdministratorInsights {
            id: intelligence
            objectName: "administratorInsights"
            visible: connectedClient.signedIn && window.section === "analytics"
            Layout.fillWidth: true
            Layout.fillHeight: true
            report: connectedClient.report
            busy: connectedClient.busy
            period: window.reportPeriod
            vehicleFilter: window.reportVehicle
            onBookingsRequested: filters => window.openBookingView(filters)
            onFleetRequested: (vehicle, availability, noStarts) => window.openFleetView(vehicle, availability, noStarts)
            onPeriodRequested: days => { window.reportPeriod = days; window.refresh(1) }
            onVehicleRequested: vehicle => { window.reportVehicle = vehicle; window.refresh(1) }
        }

        AccountAccess {
            id: accountAccess
            objectName: "connectedAccountAccess"
            visible: connectedClient.signedIn && (window.section === "accounts" || window.section === "sessions")
            Layout.fillWidth: true
            Layout.fillHeight: true
            client: connectedClient
            administrator: window.administrator && window.section !== "sessions"
        }
        ConnectedAccount {
            visible: connectedClient.signedIn && window.section === "my account"
            Layout.fillWidth: true
            Layout.fillHeight: true
            client: connectedClient
            administrator: window.administrator
            onSessionsRequested: {
                window.navigate("sessions")
                pageHeading.forceActiveFocus(Qt.TabFocusReason)
            }
        }

        GridLayout {
            visible: window.showingRegister
            Layout.fillWidth: true
            columns: window.width > 980 ? 4 : 2
            AccessibleTextField {
                id: search
                objectName: "connectedBookingSearch"
                Layout.fillWidth: true
                fieldPurpose: "Search online bookings"
                placeholderText: window.compactRail ? "Search bookings" : "Vehicle, customer or booking ID"
                maximumLength: 120
                enabled: !connectedClient.busy
                onAccepted: window.refresh(1)
            }
            StudioComboBox {
                id: statusFilter
                Accessible.name: "Booking status"
                Layout.preferredWidth: 184
                Layout.fillWidth: true
                model: ["All bookings", "Non-cancelled pickups", "Recorded rental use", "Upcoming pickups", "Overdue returns", "Missed pickups", "Reserved", "On rent", "Returned", "Cancelled"]
                currentIndex: 0
                enabled: !connectedClient.busy
                onActivated: window.refresh(1)
            }
            StudioComboBox {
                id: bookingSort
                Accessible.name: "Sort bookings"
                Layout.fillWidth: true
                model: ["Pick-up date", "Due date", "Vehicle", "Customer", "Contract value"]
                onActivated: window.refresh(1)
            }
            StudioComboBox {
                id: orderSort
                Accessible.name: "Booking sort direction"
                Layout.fillWidth: true
                model: ["Descending", "Ascending"]
                onActivated: window.refresh(1)
            }
            AccessibleTextField {
                id: bookingFrom
                Layout.fillWidth: true
                fieldPurpose: "From date"
                placeholderText: "From · YYYY-MM-DD"
                maximumLength: 10
                onAccepted: window.refresh(1)
            }
            AccessibleTextField {
                id: bookingThrough
                Layout.fillWidth: true
                fieldPurpose: "Through date"
                placeholderText: "Through · YYYY-MM-DD"
                maximumLength: 10
                onAccepted: window.refresh(1)
            }
            AccessibleTextField {
                id: vehicleFilter
                Layout.fillWidth: true
                fieldPurpose: "Vehicle ID"
                placeholderText: "Vehicle ID"
                maximumLength: 64
                onAccepted: window.refresh(1)
            }
            StudioComboBox {
                id: lengthFilter
                Layout.fillWidth: true
                visible: currentIndex > 0
                Accessible.name: "Contract length"
                model: ["All lengths", "1–2 days", "3–6 days", "7+ days"]
                onActivated: window.refresh(1)
            }
            StudioButton { text: "Search"; enabled: !connectedClient.busy; onClicked: window.refresh(1) }
        }
        GridLayout {
            visible: connectedClient.signedIn && window.fleetMode
            Layout.fillWidth: true
            uniformCellWidths: columns === 2
            columns: window.width > 925 ? 5 : 2
            AccessibleTextField {
                id: fleetSearch
                Layout.fillWidth: true
                Layout.columnSpan: parent.columns === 2 ? 2 : 1
                fieldPurpose: "Search fleet"
                placeholderText: "Model or vehicle ID"
            }
            StudioComboBox {
                id: fleetKind
                Layout.fillWidth: true
                Accessible.name: "Vehicle type"
                model: ["All types", "Cars", "Motorcycles"]
            }
            StudioComboBox {
                id: fleetAvailability
                Layout.fillWidth: true
                Accessible.name: "Availability"
                visible: window.administrator && !!connectedClient.report.summary
                model: ["All availability", "Available today", "On rent", "Reserved", "Out of service"]
                onActivated: window.fleetWithoutUse = false
            }
            StudioComboBox {
                id: fleetSort
                Layout.fillWidth: true
                Accessible.name: "Sort fleet"
                model: window.administrator ? ["Name", "Daily rate", "Booked value", "Recorded use"] : ["Name", "Daily rate"]
            }
            StudioComboBox {
                Layout.fillWidth: true
                visible: window.administrator
                Accessible.name: "Fleet reporting period"
                model: ["Last 7 days", "Last 30 days", "Last 90 days"]
                currentIndex: [7, 30, 90].indexOf(window.reportPeriod)
                enabled: !connectedClient.busy
                onActivated: { window.reportPeriod = [7, 30, 90][currentIndex]; window.refresh(1) }
            }
        }
        RowLayout {
            visible: connectedClient.signedIn && window.fleetMode && window.fleetWithoutUse
            Caption { Layout.fillWidth: true; text: "Available vehicles with no recorded use or pickups in this period" }
            StudioButton { text: "Clear filter"; onClicked: { window.fleetWithoutUse = false; fleetAvailability.currentIndex = 0 } }
        }

        GridLayout {
            id: registerLayout
            columns: window.width < 760 ? 1 : 2
            readonly property bool stacked: columns === 1
            readonly property int statusWidth: window.width < 950 ? 91 : colors.registerStatusWidth
            readonly property int amountWidth: window.width < 950 ? 100 : colors.registerAmountWidth
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: connectedClient.signedIn && !window.isReport && !window.accessMode
            columnSpacing: 12
            rowSpacing: 12
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: registerLayout.stacked ? 168 : -1
                Layout.verticalStretchFactor: registerLayout.stacked ? 3 : -1
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: window.fleetMode ? "Vehicle register" : "Booking register"
                            font.pixelSize: 17; font.weight: Font.DemiBold; color: colors.overviewInk
                            Accessible.role: Accessible.Heading
                        }
                        Caption { text: window.fleetMode ? register.count + " shown" : connectedClient.total + " matching" }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 28
                        color: colors.whiteMetal
                        radius: colors.imageRadius
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8
                            Caption { Layout.fillWidth: true; text: "VEHICLE" }
                            Caption {
                                Layout.minimumWidth: registerLayout.statusWidth
                                Layout.maximumWidth: Layout.minimumWidth
                                text: "STATUS"
                            }
                            Caption {
                                Layout.minimumWidth: registerLayout.amountWidth
                                Layout.maximumWidth: Layout.minimumWidth
                                horizontalAlignment: Text.AlignRight
                                text: window.fleetMode ? "DAILY RATE"
                                    : registerLayout.amountWidth < 112 ? "VALUE" : "CONTRACT VALUE"
                            }
                        }
                    }
                    ListView {
                        id: register
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        model: window.fleetMode ? window.fleetRows : connectedClient.bookings
                        ScrollBar.vertical: ScrollBar {}
                        delegate: ItemDelegate {
                            required property var modelData
                            objectName: window.fleetMode ? "connectedFleetRow_" + modelData.id : ""
                            width: register.width
                            height: 54
                            leftPadding: 10
                            rightPadding: 10
                            readonly property string recordStatus: window.fleetMode
                                ? (window.fleetInsight(modelData.id)
                                   ? window.availabilityLabel(window.fleetInsight(modelData.id).availability)
                                   : modelData.listed ? "Listed" : "Out of service")
                                : window.statusLabel(modelData)
                            highlighted: window.fleetMode ? window.selectedVehicle?.id === modelData.id : window.selected?.id === modelData.id
                            Accessible.name: window.fleetMode ? modelData.make + " " + modelData.model : modelData.vehicleName + " " + window.statusLabel(modelData)
                            onClicked: {
                                if (window.fleetMode) window.fleetId = modelData.id
                                else window.selectedId = modelData.id
                            }
                            background: Rectangle {
                                radius: colors.controlRadius
                                color: parent.highlighted ? colors.selectionSurface : parent.hovered ? colors.overviewHover : colors.surface
                                border.color: parent.visualFocus ? colors.overviewInk : parent.highlighted ? colors.selectionEdge : colors.overviewRule
                                border.width: parent.visualFocus ? 2 : 1
                            }
                            contentItem: RowLayout {
                                spacing: 8
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    spacing: 2
                                    Label {
                                        Layout.fillWidth: true
                                        text: window.fleetMode ? modelData.make + " " + modelData.model : modelData.vehicleName
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        color: colors.overviewInk
                                    }
                                    Caption {
                                        Layout.fillWidth: true
                                        text: window.fleetMode ? modelData.id : window.displayDate(modelData.pickup) + " – " + window.displayDate(modelData.returnDue)
                                    }
                                }
                                RowLayout {
                                    Layout.minimumWidth: registerLayout.statusWidth
                                    Layout.maximumWidth: Layout.minimumWidth
                                    spacing: 5
                                    Rectangle {
                                        implicitWidth: 5
                                        implicitHeight: 5
                                        radius: 3
                                        color: recordStatus === "Available" ? colors.successDot
                                            : recordStatus === "Overdue" || recordStatus === "Reserved" ? colors.warningDot
                                            : recordStatus === "On rent" ? colors.activeDot : colors.neutralDot
                                    }
                                    Caption { Layout.fillWidth: true; text: recordStatus }
                                }
                                Label {
                                    Layout.minimumWidth: registerLayout.amountWidth
                                    Layout.maximumWidth: Layout.minimumWidth
                                    text: window.money(window.fleetMode ? modelData.dailyRateCents : modelData.bookedValueCents)
                                    color: colors.overviewInk
                                    font.features: colors.numericFeatures
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                }
                            }
                        }
                    }
                    Caption { visible: register.count === 0 && !connectedClient.busy; text: window.fleetMode ? "No fleet records." : "No bookings match this view." }
                    RowLayout {
                        visible: !window.fleetMode && connectedClient.pageCount > 1
                        StudioButton {
                            text: "Previous"
                            enabled: connectedClient.page > 1 && !connectedClient.busy
                            onClicked: window.refresh(connectedClient.page - 1)
                        }
                        Caption { text: "Page " + connectedClient.page + " of " + connectedClient.pageCount }
                        StudioButton {
                            text: "Next"
                            enabled: connectedClient.page < connectedClient.pageCount && !connectedClient.busy
                            onClicked: window.refresh(connectedClient.page + 1)
                        }
                    }
                }
            }
            Panel {
                objectName: "connectedBookingInspector"
                visible: !window.fleetMode && window.selected !== null
                Layout.preferredWidth: registerLayout.stacked ? -1 : Math.max(210, Math.min(290, window.width * .30))
                Layout.fillWidth: registerLayout.stacked
                Layout.fillHeight: true
                Layout.preferredHeight: registerLayout.stacked ? 115 : -1
                Layout.verticalStretchFactor: registerLayout.stacked ? 2 : -1
                Flickable {
                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: bookingDetails.implicitHeight + 24
                    ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: bookingDetails
                    x: 12; y: 12; width: parent.width - 24
                    spacing: 8
                    InspectorHeading { text: "Booking details" }
                    Image {
                        id: selectedBookingPhoto
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        visible: status === Image.Ready
                        source: connectedClient.referencePhoto(window.selected?.vehicleName || "")
                        fillMode: Image.PreserveAspectFit
                    }
                    Caption { visible: selectedBookingPhoto.visible; text: "Photo shows the model." }
                    Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: window.selected?.vehicleName || ""; color: colors.overviewInk; font.weight: Font.DemiBold }
                    Caption { Layout.fillWidth: true; text: window.selected ? window.statusLabel(window.selected) + " · " + window.selected.customerName : "" }
                    Caption { Layout.fillWidth: true; wrapMode: Text.WrapAnywhere; text: window.selected?.id || "" }
                    Caption { Layout.fillWidth: true; text: window.selected ? window.displayDate(window.selected.pickup) + " – " + window.displayDate(window.selected.returnDue) : "" }
                    Caption { text: window.selected ? window.money(window.selected.bookedValueCents) + " contracted value" : "" }
                    StudioButton {
                        objectName: "connectedCheckOutBooking"
                        text: "Check out"
                        Layout.fillWidth: true
                        primaryCommand: true
                        visible: window.selectedStatus === "reserved"
                        enabled: visible && !connectedClient.busy && !window.selected.vehicleOnRent
                            && window.selected.pickup <= connectedClient.civilDate && window.selected.returnDue > connectedClient.civilDate
                        onClicked: window.confirm("check-out")
                    }
                    StudioButton {
                        objectName: "connectedReturnBooking"
                        text: "Record return"
                        Layout.fillWidth: true
                        primaryCommand: true
                        visible: window.selectedStatus === "active"
                        enabled: !connectedClient.busy
                        onClicked: window.confirm("return")
                    }
                    StudioButton {
                        text: "Cancel reservation"
                        Layout.fillWidth: true
                        visible: window.selectedStatus === "reserved"
                        enabled: !connectedClient.busy
                        onClicked: window.confirm("cancel")
                    }
                }
                }
            }
            Panel {
                objectName: "connectedFleetInspector"
                visible: window.fleetMode && !!window.selectedVehicle
                Layout.preferredWidth: registerLayout.stacked ? -1 : Math.max(215, Math.min(290, window.width * .3))
                Layout.fillWidth: registerLayout.stacked
                Layout.fillHeight: true
                Layout.preferredHeight: registerLayout.stacked ? 115 : -1
                Layout.verticalStretchFactor: registerLayout.stacked ? 2 : -1
                Flickable {
                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: vehicleDetails.implicitHeight + 24
                    ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: vehicleDetails
                    x: 12; y: 12; width: parent.width - 24
                    spacing: 8
                    InspectorHeading { text: "Vehicle details" }
                    Image {
                        id: selectedVehiclePhoto
                        Layout.fillWidth: true
                        Layout.preferredHeight: 100
                        visible: status === Image.Ready
                        source: connectedClient.referencePhoto(window.selectedVehicle ? window.selectedVehicle.make + " " + window.selectedVehicle.model : "")
                        fillMode: Image.PreserveAspectFit
                    }
                    Caption { visible: selectedVehiclePhoto.visible; text: "Photo shows the model." }
                    Label { Layout.fillWidth: true; elide: Text.ElideRight; font.weight: Font.DemiBold; text: window.selectedVehicle ? window.selectedVehicle.make + " " + window.selectedVehicle.model : "" }
                    Caption {
                        Layout.fillWidth: true
                        visible: !!window.selectedVehicleInsight
                        text: window.selectedVehicleInsight ? window.availabilityLabel(window.selectedVehicleInsight.availability)
                            + " · Next pickup " + window.displayDate(window.selectedVehicleInsight.nextPickup || "") : ""
                    }
                    Caption {
                        Layout.fillWidth: true
                        visible: !!window.selectedVehicleInsight
                        text: window.selectedVehicleInsight ? window.money(window.selectedVehicleInsight.bookedValueCents)
                            + " booked · " + window.selectedVehicleInsight.utilisationPercent + "% use" : ""
                    }
                    Loader {
                        id: vehicleEditor
                        Layout.fillWidth: true
                        active: window.administrator && !!window.selectedVehicle
                        sourceComponent: Component {
                            ColumnLayout {
                                AccessibleTextField {
                                    id: rate
                                    objectName: "connectedDailyRate"
                                    Layout.fillWidth: true
                                    fieldPurpose: "Daily rate in ZAR"
                                    placeholderText: "Daily rate (ZAR)"
                                    text: window.selectedVehicle ? (window.selectedVehicle.dailyRateCents / 100).toFixed(2) : ""
                                    validator: DoubleValidator { bottom: 0.01; top: 100000; decimals: 2; locale: "C"; notation: DoubleValidator.StandardNotation }
                                }
                                CheckBox { id: listed; text: "List for reservations"; checked: !!window.selectedVehicle?.listed }
                                StudioButton {
                                    text: "Save vehicle"
                                    objectName: "connectedSaveVehicle"
                                    Layout.fillWidth: true
                                    primaryCommand: true
                                    enabled: rate.acceptableInput && !connectedClient.busy
                                    onClicked: connectedClient.saveVehicle(window.selectedVehicle.id, Math.round(Number(rate.text) * 100), listed.checked)
                                }
                                Connections {
                                    target: window
                                    function onSelectedVehicleChanged() {
                                        rate.text = window.selectedVehicle ? (window.selectedVehicle.dailyRateCents / 100).toFixed(2) : ""
                                        listed.checked = !!window.selectedVehicle?.listed
                                    }
                                }
                            }
                        }
                    }
                    StudioButton {
                        text: "View vehicle bookings"
                        Layout.fillWidth: true
                        enabled: !!window.selectedVehicle && !connectedClient.busy
                        onClicked: window.openBookingView({vehicle: window.selectedVehicle.id})
                    }
                }
                }
            }
        }
    }
    }

    Connections {
        target: connectedClient
        function onAccessKeyIssued(email, accessKey, needsSignIn, recovery) {
            issuedKey.issuedEmail = email
            issuedKey.keyText = accessKey
            issuedKey.needsSignIn = needsSignIn
            issuedKey.copied = false
            issuedKey.recovery = recovery
            issuedKey.open()
        }
        function onChanged() {
            if (!connectedClient.signedIn && !connectedClient.busy) {
                window.section = "bookings"
                window.openedSession = false
                signInForm.legacySignIn = false
                window.reportPeriod = 30
                window.selectedId = ""
                window.fleetId = ""
                window.fleetWithoutUse = false
                window.fleetIdleVehicle = ""
                window.reportVehicle = ""
                fleetSearch.clear()
                fleetKind.currentIndex = 0
                fleetAvailability.currentIndex = 0
                fleetSort.currentIndex = 0
                search.clear()
                bookingFrom.clear()
                bookingThrough.clear()
                vehicleFilter.clear()
                lengthFilter.currentIndex = 0
                statusFilter.currentIndex = 0
            } else if (connectedClient.signedIn && !window.openedSession) {
                window.openedSession = true
                window.section = window.administrator ? "overview" : "bookings"
            }
        }
    }
    Dialog {
        id: issuedKey
        objectName: "connectedIssuedKeyDialog"
        property string issuedEmail: ""
        property string keyText: ""
        property bool needsSignIn: false
        property bool copied: false
        property bool recovery: false
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(500, window.width - 48)
        modal: true
        closePolicy: Popup.NoAutoClose
        title: recovery ? "Password setup link" : "New access key"
        standardButtons: Dialog.Ok
        onClosed: { issuedKey.keyText = ""; issuedKey.issuedEmail = ""; issuedKey.copied = false }
        background: Rectangle { color: colors.surface; radius: colors.panelRadius; border.color: colors.overviewRule }
        contentItem: ColumnLayout {
            spacing: 10
            Caption { Layout.fillWidth: true; text: issuedKey.issuedEmail }
            Caption {
                Layout.fillWidth: true
                text: issuedKey.recovery ? "Share this link privately with the account holder. It expires in 30 minutes and can be used once."
                    : "Save this key in a password manager or share it securely with the account holder. It is shown once."
                        + (issuedKey.needsSignIn ? " Sign in again using the new key." : "")
            }
            AccessibleTextField {
                Layout.fillWidth: true
                fieldPurpose: issuedKey.recovery ? "Password setup link" : "New access key"
                text: issuedKey.recovery ? connectedClient.recoveryLink(issuedKey.keyText) : issuedKey.keyText
                readOnly: true
                selectByMouse: true
            }
            StudioButton {
                text: issuedKey.copied ? "Copied" : issuedKey.recovery ? "Copy link" : "Copy access key"
                onClicked: {
                    if (issuedKey.recovery) connectedClient.copyRecoveryLink(issuedKey.keyText)
                    else connectedClient.copyAccessKey(issuedKey.keyText)
                    issuedKey.copied = true
                }
            }
        }
    }
    ConfirmActionDialog {
        id: confirmation
        acceptName: "connectedConfirmBookingAction"
        anchors.centerIn: parent
        cobaltStyle: true
        title: window.pendingAction === "check-out" ? "Check out vehicle" : window.pendingAction === "return" ? "Record return" : "Cancel reservation"
        question: window.pendingAction === "cancel" ? "Cancel this reservation and release its dates?" : "Apply this change to the shared booking?"
        canAccept: connectedClient.signedIn && !connectedClient.busy
        fallbackFocusTo: search
        onConfirmed: connectedClient.changeBooking(window.pendingId, window.pendingAction)
    }
}
