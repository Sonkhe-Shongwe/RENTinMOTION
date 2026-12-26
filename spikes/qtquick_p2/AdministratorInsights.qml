import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: insights
    property var report: ({})
    property bool busy: false
    property bool offline: false
    property bool showHeading: true
    property alias initialFocus: periodPicker
    property bool full: false
    property int measure: 0
    property int intervalIndex: -1
    property int queueIndex: 0
    property int rank: 0
    property int period: 30
    signal bookingsRequested(var filters)
    signal fleetRequested(string vehicle, string availability, bool noStarts)
    signal periodRequested(int days)
    readonly property var totals: report.summary || null
    readonly property var intervals: report.intervals || []
    readonly property var selectedInterval: intervals[intervalIndex] || defaultInterval()
    readonly property var measures: offline ? ["Booked value", "Completed value", "Rental starts"]
                                             : ["Booked value", "Returned value", "Utilisation", "Bookings"]
    readonly property var keys: offline ? ["bookedValueCents", "returnedValueCents", "bookingCount"]
                                         : ["bookedValueCents", "returnedValueCents", "utilisationPercent", "bookingCount"]
    readonly property var statuses: offline ? ["all", "history", "all"] : ["booked", "returned", "usage", "all"]
    readonly property var queueKeys: offline ? ["overdue", "dueToday"] : ["overdue", "upcoming", "pastPickup"]
    readonly property var queueNames: offline ? ["Overdue returns", "Due today"] : ["Overdue returns", "Upcoming pickups", "Past pickups"]
    readonly property var operationalQueue: report.queues ? report.queues[queueKeys[queueIndex]] : null
    readonly property var fleetRanking: rankVehicles()
    readonly property bool percentMeasure: !offline && measure === 2
    readonly property real chartMax: percentMeasure ? 100 : Math.max(1, ...intervals.map(item => item[keys[measure]]))
    readonly property int plottedIntervals: intervals.length
    readonly property int rankedVehicles: fleetRanking.length
    readonly property real plotWidth: trendPlot.width

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: content.implicitHeight
    ScrollBar.vertical: ScrollBar {}
    DesignTokens { id: colors }

    function money(value) { return "R " + Number(value / 100).toLocaleString(Qt.locale("en_GB"), "f", 2) }
    function percent(value) { return Number(value).toLocaleString(Qt.locale("en_GB"), "g", 4) + "%" }
    function date(value, year) {
        return value ? Qt.formatDate(new Date(value + "T12:00:00"), year ? "d MMM yyyy" : "d MMM") : "—"
    }
    function range(item) {
        return item.from === item.through ? date(item.from, true) : date(item.from, false) + " – " + date(item.through, true)
    }
    function number(item) {
        if (!item) return "—"
        const value = item[keys[measure]]
        return measure < 2 ? money(value) : percentMeasure ? percent(value) : String(value)
    }
    function scale(value) {
        if (insights.percentMeasure) return insights.percent(value)
        if (insights.measure >= 2) return String(Math.round(value))
        return value >= 100000 ? "R " + (value / 100000).toFixed(1) + "k" : "R " + Math.round(value / 100)
    }
    function defaultInterval() {
        for (let i = intervals.length - 1; i >= 0; --i)
            if (intervals[i][keys[measure]] > 0) return intervals[i]
        return intervals[intervals.length - 1] || null
    }
    function rankVehicles() {
        const field = offline ? ["bookedValueCents", "starts"][rank] : ["bookedValueCents", "occupiedDays", "starts"][rank]
        const vehicles = (report.vehicles || []).filter(item => !offline || item.starts > 0)
        return vehicles.sort((left, right) => (right[field] - left[field]) || left.id.localeCompare(right.id)).slice(0, offline ? 8 : vehicles.length)
    }
    function availability(status) {
        return ({available:"Available", onRent:"On rent", reserved:"Reserved", outOfService:"Out of service"})[status] || "—"
    }
    function drill(status, interval, vehicle, query) {
        bookingsRequested({status: status || "all", from: interval?.from || "", through: interval?.through || "",
                           vehicle: vehicle || "", q: query || ""})
    }
    function openTrendRecord() { if (selectedInterval) drill(statuses[measure], selectedInterval) }
    onReportChanged: intervalIndex = -1

    component TextLabel: Label {
        font.family: colors.shellFontFamily
        font.pixelSize: 13
        color: colors.overviewInk
    }
    component Muted: TextLabel { color: colors.overviewMuted; font.pixelSize: 12; wrapMode: Text.WordWrap }
    component Title: TextLabel { font.pixelSize: 19; font.weight: Font.DemiBold }
    component Card: Rectangle {
        color: colors.surface
        border.color: colors.overviewRule
        radius: colors.panelRadius
        Layout.fillWidth: true
    }
    component Metric: ItemDelegate {
        id: metric
        property string detail: ""
        property string value: ""
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 230
        Layout.preferredHeight: 102
        Accessible.name: text + ", " + value + ", " + detail
        background: Rectangle {
            radius: colors.panelRadius
            color: metric.hovered || metric.visualFocus ? colors.overviewHover : colors.surface
            border.width: metric.visualFocus ? 2 : 1
            border.color: metric.visualFocus ? colors.overviewInk : colors.overviewRule
        }
        contentItem: ColumnLayout {
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                TextLabel { Layout.fillWidth: true; text: metric.text; elide: Text.ElideRight; font.weight: Font.DemiBold }
                Muted { text: "›" }
            }
            Title { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: 27; font.features: colors.numericFeatures; text: metric.value }
            Muted { Layout.fillWidth: true; maximumLineCount: 2; elide: Text.ElideRight; text: metric.detail }
        }
    }

    ColumnLayout {
        id: content
        width: insights.width - 8
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 3
                Title { visible: insights.showHeading; text: insights.full ? "Rental analytics" : "Fleet overview" }
                Muted {
                    text: insights.report.today ? "As of " + insights.date(insights.report.today, true) + (insights.offline ? " · Local records" : " · SAST")
                                                  : insights.offline ? "Local snapshots are unavailable." : "Monitor fleet availability, contract value and handovers."
                }
            }
            Item { Layout.fillWidth: true }
            StudioComboBox {
                id: periodPicker
                Accessible.name: "Reporting period"
                Layout.preferredWidth: 152
                model: ["Last 7 days", "Last 30 days", "Last 90 days"]
                currentIndex: [7, 30, 90].indexOf(insights.period)
                enabled: !insights.busy
                onActivated: insights.periodRequested([7, 30, 90][currentIndex])
            }
        }
        Card {
            visible: !insights.totals
            Layout.preferredHeight: 87
            Muted { anchors.centerIn: parent; text: insights.busy ? "Loading fleet intelligence…" : "Refresh the workspace to load fleet intelligence." }
        }
        GridLayout {
            Layout.fillWidth: true
            columnSpacing: 8
            rowSpacing: 8
            columns: insights.width >= 780 ? 4 : 2
            visible: !!insights.totals
            Metric {
                text: "Booked value"
                value: insights.totals ? insights.money(insights.totals.bookedValueCents) : "—"
                detail: insights.totals ? insights.totals.starts + (insights.offline ? " rental starts" : " non-cancelled pickups") : ""
                onClicked: insights.drill("booked", {from:insights.report.start, through:insights.report.today})
            }
            Metric {
                text: insights.offline ? "Completed value" : "Returned rental value"
                value: insights.totals ? insights.money(insights.totals.returnedValueCents) : "—"
                detail: "Contract value at scheduled pickup"
                onClicked: insights.drill(insights.offline ? "history" : "returned", {from:insights.report.start, through:insights.report.today})
            }
            Metric {
                text: insights.offline ? "Rental starts" : "Recorded utilisation"
                value: insights.totals ? (insights.offline ? String(insights.totals.starts) : insights.percent(insights.totals.utilisationPercent)) : "—"
                detail: insights.totals ? (insights.offline ? "Contracts started in this period" : insights.totals.occupiedDays + " recorded vehicle-days") : ""
                onClicked: insights.drill(insights.offline ? "all" : "usage", {from:insights.report.start, through:insights.report.today})
            }
            Metric {
                text: "Available today"
                value: insights.totals ? insights.totals.available + " / " + insights.totals.registered : "—"
                detail: insights.offline ? "Available in the local vehicle register" : "Listed with no current hold"
                onClicked: insights.fleetRequested("", "available", false)
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: insights.full && !insights.offline || insights.width < 840 ? 1 : 2
            columnSpacing: 12
            rowSpacing: 12
            visible: !!insights.totals
            Card {
                Layout.preferredWidth: 570
                Layout.preferredHeight: chartCard.implicitHeight + 28
                ColumnLayout {
                    id: chartCard
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8
                    Title { text: "Rental trends" }
                    Muted { text: insights.date(insights.report.start, false) + " – " + insights.date(insights.report.today, true) }
                    RowLayout {
                        Layout.fillWidth: true
                        Repeater {
                            model: insights.measures
                            StudioButton {
                                required property int index
                                required property string modelData
                                text: modelData
                                baseWidth: 75
                                primaryCommand: index === insights.measure
                                onClicked: { insights.measure = index; insights.intervalIndex = -1 }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Item {
                            Layout.preferredWidth: insights.measure < 2 ? 53 : 33
                            Layout.maximumWidth: Layout.preferredWidth
                            Layout.preferredHeight: (insights.full ? 188 : 154) - 28
                            Layout.alignment: Qt.AlignTop
                            Repeater {
                                model: [1, 0.5, 0]
                                Muted {
                                    required property real modelData
                                    anchors.right: parent.right
                                    y: 5 + (parent.height - height - 4) * (1 - modelData)
                                    horizontalAlignment: Text.AlignRight
                                    text: insights.scale(insights.chartMax * modelData)
                                }
                            }
                        }
                    Rectangle {
                        id: trendPlot
                        Layout.fillWidth: true
                        Layout.minimumWidth: 140
                        Layout.preferredHeight: insights.full ? 188 : 154
                        color: colors.whiteMetal
                        radius: colors.controlRadius
                        border.color: colors.overviewRule
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            anchors.bottomMargin: 28
                            Repeater {
                                model: 3
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Rectangle { Layout.fillWidth: true; height: 1; color: colors.overviewRule }
                                    Item { Layout.fillHeight: true }
                                }
                            }
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 3
                            Repeater {
                                model: insights.intervals
                                ItemDelegate {
                                    id: bar
                                    required property int index
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    padding: 0
                                    readonly property bool selected: insights.selectedInterval?.from === modelData.from
                                    Accessible.name: insights.range(modelData) + ", " + insights.number(modelData)
                                    ToolTip.visible: hovered
                                    ToolTip.text: Accessible.name
                                    onClicked: insights.intervalIndex = index
                                    background: Rectangle {
                                        color: bar.selected || bar.hovered ? colors.selectionSurface : "transparent"
                                        border.color: bar.visualFocus ? colors.overviewInk : "transparent"
                                        radius: colors.imageRadius
                                    }
                                    contentItem: Item {
                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: 20
                                            width: Math.min(39, parent.width * .65)
                                            height: Math.max(0, ((parent?.height || 0) - 26) * (bar.modelData?.[insights.keys[insights.measure]] || 0) / insights.chartMax)
                                            radius: 3
                                            color: bar.selected ? colors.activeInk : colors.cobaltHover
                                        }
                                        Muted {
                                            anchors.bottom: parent.bottom
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: parent.width
                                            visible: width >= 42 || bar.index % 2 === 0
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            wrapMode: Text.NoWrap
                                            text: insights.date(bar.modelData.from, false)
                                        }
                                    }
                                }
                            }
                        }
                        Muted {
                            anchors.centerIn: parent
                            visible: !insights.intervals.some(item => item[insights.keys[insights.measure]] > 0)
                            text: "No activity for this measure in the selected period."
                        }
                    }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        StudioComboBox {
                            id: intervalPicker
                            Accessible.name: "Chart interval"
                            Layout.fillWidth: true
                            model: insights.intervals.map(insights.range)
                            currentIndex: insights.intervals.findIndex(item => item.from === insights.selectedInterval?.from)
                            onActivated: insights.intervalIndex = currentIndex
                        }
                        TextLabel { text: insights.number(insights.selectedInterval); font.weight: Font.DemiBold }
                        StudioButton { text: insights.offline ? "View rentals" : "View bookings"; enabled: !!insights.selectedInterval && !insights.busy; onClicked: insights.openTrendRecord() }
                    }
                    Muted {
                        Layout.fillWidth: true
                        text: insights.offline ? ["Stored contract totals. Payment data is unavailable.",
                               "Returned and archived contract totals by start date.", "Contracts grouped by their local start date."][insights.measure] :
                              ["Stored daily rates × contract days. Payment data is unavailable.",
                               "Returned rental contract value by scheduled pickup.",
                               "Recorded occupied days / registered vehicle-days.",
                               "All scheduled pickups, including cancellations."][insights.measure]
                    }
                }
            }
            Card {
                visible: !insights.full || insights.offline
                Layout.preferredWidth: 340
                Layout.preferredHeight: queueCard.implicitHeight + 28
                Layout.alignment: Qt.AlignTop
                ColumnLayout {
                    id: queueCard
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8
                    Title { text: "Operations queue" }
                    Muted { text: "Prioritise handovers and follow-ups" }
                    StudioComboBox {
                        Accessible.name: "Operational alerts"
                        Layout.fillWidth: true
                        model: insights.queueNames.map((name, index) => name + "  ·  " + (insights.report.queues?.[insights.queueKeys[index]]?.total || 0))
                        currentIndex: insights.queueIndex
                        onActivated: insights.queueIndex = currentIndex
                    }
                    Muted {
                        Layout.fillWidth: true
                        text: insights.offline ? ["Follow up and record the return after handover.", "Prepare for today’s scheduled returns."][insights.queueIndex] :
                              ["Confirm the vehicle’s location and record the return after handover.",
                               "Confirm vehicle readiness before the next seven days of pickups.",
                               "Confirm collection or release the reservation."][insights.queueIndex]
                    }
                    Muted { visible: !insights.operationalQueue?.total; text: "No records in this queue." }
                    Repeater {
                        model: insights.operationalQueue?.bookings || []
                        StudioButton {
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData.vehicleName + "  ·  " + insights.date(insights.queueIndex === 0 || insights.offline ? modelData.returnDue : modelData.pickup, false)
                            Accessible.name: text + " " + modelData.id
                            enabled: !insights.busy
                            onClicked: insights.drill("all", null, "", modelData.id)
                        }
                    }
                    StudioButton {
                        text: "Open queue"
                        enabled: !!insights.operationalQueue?.total && !insights.busy
                        onClicked: insights.drill(insights.queueKeys[insights.queueIndex])
                    }
                }
            }
        }
        Card {
            visible: insights.full && !insights.offline && !!insights.totals
            Layout.preferredHeight: analyticsActions.implicitHeight + 24
            RowLayout {
                id: analyticsActions
                anchors.fill: parent
                anchors.margins: 12
                StudioButton {
                    text: "Cancellation share  " + (insights.totals?.cancellationPercent ?? 0) + "%"
                    onClicked: insights.drill("cancelled", {from:insights.report.start, through:insights.report.today})
                }
                Muted {
                    Layout.fillWidth: true
                    text: insights.totals?.availableWithoutStarts?.length
                        ? insights.totals.availableWithoutStarts.length + " available vehicles have no pickups in this period. Review their listing and rate."
                        : "All available vehicles have recorded pickups in this period."
                }
                StudioButton {
                    visible: !!insights.totals?.availableWithoutStarts?.length
                    text: "Review fleet"
                    onClicked: insights.fleetRequested("", "available", true)
                }
            }
        }
        Card {
            visible: !!insights.totals
            Layout.preferredHeight: ranking.implicitHeight + 28
            ColumnLayout {
                id: ranking
                anchors.fill: parent
                anchors.margins: 14
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    Title { text: "Vehicle performance" }
                    Item { Layout.fillWidth: true }
                    StudioComboBox {
                        Accessible.name: "Rank vehicles by"
                        Layout.preferredWidth: 140
                        model: insights.offline ? ["Booked value", "Rental starts"] : ["Booked value", "Recorded use", "Bookings"]
                        currentIndex: insights.rank
                        onActivated: insights.rank = currentIndex
                    }
                }
                Muted { visible: insights.fleetRanking.length === 0; text: "No vehicle starts in this reporting period." }
                Repeater {
                    model: insights.fleetRanking
                    RowLayout {
                        required property int index
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 10
                        Muted { Layout.preferredWidth: 20; text: index + 1; horizontalAlignment: Text.AlignRight; font.features: colors.numericFeatures }
                        ItemDelegate {
                            id: vehicleLink
                            Layout.fillWidth: true
                            text: modelData.name
                            implicitHeight: 44
                            enabled: !insights.busy
                            Accessible.name: modelData.name + ", open fleet record"
                            onClicked: insights.fleetRequested(modelData.id, "", false)
                            contentItem: TextLabel { text: vehicleLink.text; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold }
                            background: Rectangle {
                                radius: colors.controlRadius
                                color: vehicleLink.hovered || vehicleLink.visualFocus ? colors.overviewHover : colors.surface
                                border.color: vehicleLink.visualFocus ? colors.overviewInk : "transparent"
                            }
                        }
                        Muted {
                            visible: !insights.offline
                            Layout.minimumWidth: colors.registerStatusWidth
                            Layout.maximumWidth: Layout.minimumWidth
                            text: insights.availability(modelData.availability)
                        }
                        TextLabel {
                            Layout.minimumWidth: colors.registerAmountWidth
                            Layout.maximumWidth: Layout.minimumWidth
                            horizontalAlignment: Text.AlignRight
                            font.features: colors.numericFeatures
                            text: insights.money(modelData.bookedValueCents)
                        }
                        StudioButton {
                            Layout.minimumWidth: 82
                            Layout.maximumWidth: Layout.minimumWidth
                            font.features: colors.numericFeatures
                            text: insights.offline || insights.rank === 2 ? modelData.starts + (modelData.starts === 1 ? " start" : " starts") : insights.percent(modelData.utilisationPercent)
                            Accessible.name: (insights.offline || insights.rank === 2 ? "Rental starts for " : "Recorded use for ") + modelData.name + " " + text
                            enabled: !insights.busy
                            onClicked: insights.drill(insights.offline || insights.rank === 2 ? "all" : "usage", {from:insights.report.start, through:insights.report.today}, modelData.id)
                        }
                    }
                }
            }
        }
    }
}
