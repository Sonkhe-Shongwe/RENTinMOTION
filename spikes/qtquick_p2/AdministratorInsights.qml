import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: insights
    property var report: ({})
    property bool busy: false
    property bool offline: false
    property int period: 30
    property string vehicleFilter: ""
    property int measure: 0
    property int intervalIndex: -1
    property int rank: 0
    property alias initialFocus: periodPicker
    signal bookingsRequested(var filters)
    signal fleetRequested(string vehicle, string availability, bool withoutUse)
    signal periodRequested(int days)
    signal vehicleRequested(string id)

    readonly property var totals: report.summary || null
    readonly property var prior: report.previous?.hasRecords ? report.previous : null
    readonly property var intervals: report.intervals || []
    readonly property var vehicles: report.vehicles || []
    readonly property var selection: intervals[intervalIndex] || intervals[intervals.length - 1]
    readonly property var measures: offline ? ["Booked value", "Completed value", "Utilisation", "Rental starts"]
        : ["Booked value", "Returned value", "Utilisation", "Bookings", "Cancellations"]
    readonly property var keys: offline ? ["bookedValueCents", "returnedValueCents", "utilisationPercent", "bookingCount"]
        : ["bookedValueCents", "returnedValueCents", "utilisationPercent", "bookingCount", "cancellations"]
    readonly property var statuses: offline ? ["all", "history", "usage", "all"] : ["booked", "returned", "usage", "all", "cancelled"]
    readonly property bool percentMeasure: measure === 2
    readonly property int plottedIntervals: intervals.length
    readonly property int rankedVehicles: ranking.length
    readonly property real plotWidth: trendPlot.graphWidth
    readonly property bool wide: width >= 760
    readonly property var ranking: rankVehicles()
    readonly property var idle: report.idleVehicleIds
    readonly property var contracts: report.contracts
    readonly property var lengths: [{key:"short", label:"1–2 days"}, {key:"standard", label:"3–6 days"}, {key:"extended", label:"7+ days"}]
    readonly property var points: intervals.map((bucket, index) => {
        const earlier = prior?.intervals[index]
        return {value: bucket[keys[measure]], previous: earlier?.[keys[measure]] || 0,
            label: date(bucket.from, false) + (period !== 7 && index === intervals.length - 1 ? "*" : ""),
            detail: range(bucket.from, bucket.through) + " · " + valueText(bucket[keys[measure]])
                + (earlier ? "\nPrior " + range(earlier.from, earlier.through) + " · " + valueText(earlier[keys[measure]]) : "")}
    })
    readonly property real chartMax: percentMeasure ? 100 : Math.max(1, ...points.map(point => Math.max(point.value, point.previous)))

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: content.implicitHeight
    ScrollBar.vertical: ScrollBar {}
    DesignTokens { id: colors }

    function money(value) { return "R " + Number(value / 100).toLocaleString(Qt.locale("en_GB"), "f", 2) }
    function percent(value) { return Number(Number(value).toFixed(1)) + "%" }
    function date(value, year) { return value ? Qt.formatDate(new Date(value + "T12:00:00"), year ? "d MMM yyyy" : "d MMM") : "—" }
    function range(from, through) { return from === through ? date(from, true) : date(from, false) + " – " + date(through, true) }
    function valueText(value) { return measure < 2 ? money(value) : percentMeasure ? percent(value) : String(value) }
    function scopeLabel(value) {
        if (percentMeasure) return percent(value)
        if (measure >= 2) return String(Math.round(value))
        return value >= 100000 ? "R " + (value / 100000).toFixed(1) + "k" : "R " + Math.round(value / 100)
    }
    function signed(value) { return value < 0 ? "−" : value > 0 ? "+" : "" }
    function compare(value, earlier, formatter, rate, cancellation) {
        if (earlier === undefined) return {detail: "No prior benchmark"}
        const baseline = "Prior " + formatter(earlier)
        const change = value - earlier
        if (change === 0) return {detail: "No change vs prior", baseline}
        if (!rate && earlier === 0) return {detail: "Percentage change unavailable", baseline}
        const direction = change > 0 ? 1 : -1
        const magnitude = rate ? Math.abs(change) : Math.abs(change) * 100 / earlier
        const amount = magnitude < 0.05 ? "<0.1" : Number(magnitude.toFixed(1))
        return {detail: amount + (rate ? " pp" : "%") + " vs prior", baseline, direction,
            tone: cancellation ? (direction > 0 ? "warning" : "success") : "active"}
    }
    function rankVehicles() {
        const field = ["bookedValueCents", "occupiedDays", "starts"][rank]
        return vehicles.filter(item => vehicleFilter ? item.id === vehicleFilter : !offline || item.starts > 0 || item.occupiedDays > 0)
            .sort((left, right) => right[field] - left[field] || left.id.localeCompare(right.id)).slice(0, offline ? 12 : vehicles.length)
    }
    function drill(status, from, through, vehicle, length) {
        bookingsRequested({status, from: from || "", through: through || "", vehicle: vehicle || "", length: length || ""})
    }
    function openTrendRecord() {
        if (selection) drill(statuses[measure], selection.from, selection.through, vehicleFilter)
    }
    function openLength(length) { drill(offline ? "all" : "booked", report.start, report.today, vehicleFilter, length) }
    onReportChanged: intervalIndex = -1

    component TextLabel: Label { color: colors.overviewInk; font.pixelSize: 13 }
    component Muted: TextLabel { color: colors.overviewMuted; font.pixelSize: 12; wrapMode: Text.WordWrap }
    component Title: TextLabel { font.pixelSize: 19; font.weight: Font.DemiBold; Accessible.role: Accessible.Heading }
    component Card: Rectangle {
        Layout.fillWidth: true
        color: colors.surface
        border.color: colors.overviewRule
        radius: colors.panelRadius
    }
    component Metric: DashboardMetric {
        property var benchmark: ({})
        enabled: !insights.busy
        detail: benchmark.detail || ""
        priorLabel: benchmark.baseline || ""
        direction: benchmark.direction || 0
        tone: benchmark.tone || "neutral"
    }

    ColumnLayout {
        id: content
        width: insights.width - 8
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            StudioComboBox {
                id: vehiclePicker
                Accessible.name: "Reporting vehicle"
                Layout.fillWidth: true
                Layout.preferredWidth: 220
                Layout.maximumWidth: 250
                model: ["All vehicles", ...insights.vehicles.map(item => item.name + " · " + item.id)]
                currentIndex: insights.vehicles.findIndex(item => item.id === insights.vehicleFilter) + 1
                enabled: !insights.busy
                onActivated: insights.vehicleRequested(insights.vehicles[currentIndex - 1]?.id || "")
            }
            StudioComboBox {
                id: periodPicker
                Accessible.name: "Reporting period"
                Layout.preferredWidth: 142
                model: ["Last 7 days", "Last 30 days", "Last 90 days"]
                currentIndex: [7, 30, 90].indexOf(insights.period)
                enabled: !insights.busy
                onActivated: insights.periodRequested([7, 30, 90][currentIndex])
            }
            Item { Layout.fillWidth: true }
        }
        Muted {
            Layout.fillWidth: true
            text: !insights.totals ? (insights.busy ? "Loading performance…" : "Refresh to load performance.")
                : insights.prior ? insights.range(insights.report.start, insights.report.today) + " · Prior "
                    + insights.range(insights.prior.start, insights.prior.through) + " · "
                    + insights.prior.summary.bookingCount + (insights.offline ? " prior rental starts" : " prior scheduled pickups")
                : "No recorded activity in the previous equivalent period."
        }
        GridLayout {
            visible: !!insights.totals
            Layout.fillWidth: true
            columns: insights.width >= 780 ? 4 : 2
            uniformCellWidths: true
            uniformCellHeights: true
            columnSpacing: 8
            rowSpacing: 8
            Metric {
                text: "Booked value"
                glyph: "receipt-text"
                value: insights.money(insights.totals?.bookedValueCents || 0)
                benchmark: insights.compare(insights.totals?.bookedValueCents || 0, insights.prior?.summary.bookedValueCents, insights.money, false, false)
                onClicked: insights.drill(insights.offline ? "all" : "booked", insights.report.start, insights.report.today, insights.vehicleFilter)
            }
            Metric {
                text: "Recorded utilisation"
                glyph: "activity"
                value: insights.percent(insights.totals?.utilisationPercent || 0)
                benchmark: insights.compare(insights.totals?.utilisationPercent || 0, insights.prior?.summary.utilisationPercent, insights.percent, true, false)
                onClicked: insights.drill("usage", insights.report.start, insights.report.today, insights.vehicleFilter)
            }
            Metric {
                text: insights.offline ? "Rental starts" : "Scheduled pickups"
                glyph: "calendar-clock"
                value: String(insights.totals?.bookingCount || 0)
                benchmark: insights.compare(insights.totals?.bookingCount || 0, insights.prior?.summary.bookingCount, value => String(value), false, false)
                onClicked: insights.drill("all", insights.report.start, insights.report.today, insights.vehicleFilter)
            }
            Metric {
                text: insights.offline ? "Contract length" : "Cancellation share"
                glyph: insights.offline ? "timer" : "calendar-x-2"
                value: insights.offline ? (insights.contracts?.averageDays != null ? Number(insights.contracts.averageDays).toFixed(1) + " days" : "—")
                    : insights.totals?.bookingCount ? insights.percent(insights.totals.cancellationPercent) : "—"
                benchmark: insights.offline ? {detail: "Average scheduled term"}
                    : insights.totals?.bookingCount ? insights.compare(insights.totals.cancellationPercent,
                        insights.prior?.summary.bookingCount ? insights.prior.summary.cancellationPercent : undefined, insights.percent, true, true)
                    : {detail: "No scheduled pickups"}
                onClicked: insights.drill(insights.offline ? "all" : "cancelled", insights.report.start, insights.report.today, insights.vehicleFilter)
            }
        }

        Card {
            visible: !!insights.totals
            Layout.preferredHeight: chartBody.implicitHeight + 32
            ColumnLayout {
                id: chartBody
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Title { Layout.fillWidth: true; text: "Performance over time" }
                    Rectangle { width: 16; height: 3; radius: 1; color: colors.activeInk; Accessible.ignored: true }
                    Muted { text: "Selected" }
                    RowLayout {
                        visible: !!insights.prior
                        Layout.leftMargin: 8
                        spacing: 3
                        Accessible.ignored: true
                        Repeater { model: 3; Rectangle { width: 4; height: 2; color: colors.overviewMuted } }
                    }
                    Muted { visible: !!insights.prior; text: "Prior" }
                }
                RowLayout {
                    visible: insights.wide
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
                StudioComboBox {
                    visible: !insights.wide
                    Layout.fillWidth: true
                    Accessible.name: "Trend measure"
                    model: insights.measures
                    currentIndex: insights.measure
                    onActivated: { insights.measure = currentIndex; insights.intervalIndex = -1 }
                }
                InsightLinePlot {
                    id: trendPlot
                    Layout.fillWidth: true
                    points: insights.points
                    plotHeight: insights.height < 580 ? 184 : 216
                    ceiling: insights.chartMax
                    compare: !!insights.prior
                    selected: insights.intervalIndex >= 0 ? insights.intervalIndex : insights.points.length - 1
                    axisText: insights.scopeLabel
                    onPointSelected: index => insights.intervalIndex = index
                }
                Muted {
                    visible: !insights.points.some(point => point.value > 0 || point.previous > 0)
                    text: "No activity for this measure in either displayed period."
                }
                RowLayout {
                    Layout.fillWidth: true
                    StudioComboBox {
                        Accessible.name: "Chart interval"
                        Layout.fillWidth: true
                        model: insights.intervals.map(item => insights.range(item.from, item.through))
                        currentIndex: trendPlot.selected
                        onActivated: insights.intervalIndex = currentIndex
                    }
                    TextLabel {
                        text: insights.selection ? insights.valueText(insights.selection[insights.keys[insights.measure]]) : "—"
                        font.weight: Font.DemiBold
                        font.features: colors.numericFeatures
                    }
                    StudioButton { text: insights.offline ? "View rentals" : "View bookings"; enabled: !!insights.selection && !insights.busy; onClicked: insights.openTrendRecord() }
                }
                Muted {
                    Layout.fillWidth: true
                    visible: !!insights.prior && !!insights.prior.intervals[trendPlot.selected]
                    text: {
                        const item = insights.prior?.intervals[trendPlot.selected]
                        return item ? "Prior " + insights.range(item.from, item.through) + " · " + insights.valueText(item[insights.keys[insights.measure]]) : ""
                    }
                }
                Muted {
                    Layout.fillWidth: true
                    text: (insights.offline ? ["Stored contract totals. Payment data is unavailable.",
                        "Returned and archived contract value by start date.", "Recorded rental date ranges as a share of registered vehicle-days.",
                        "Contracts grouped by local start date."][insights.measure]
                        : ["Non-cancelled contract value by scheduled pickup. Payment data is unavailable.",
                           "Returned contract value by scheduled pickup. Payment data is unavailable.",
                           "Recorded occupied days as a share of registered vehicle-days.",
                           "Scheduled pickups, including cancellations.", "Cancellations by scheduled pickup date."][insights.measure])
                        + (insights.period !== 7 ? " * Short interval, matched by number of days. " : " ") + "Today is in progress."
                }
            }
        }
        GridLayout {
            visible: !!insights.totals
            Layout.fillWidth: true
            columns: insights.wide ? 2 : 1
            columnSpacing: 12
            rowSpacing: 12
            Card {
                Layout.preferredWidth: 360
                Layout.alignment: Qt.AlignTop
                Layout.preferredHeight: durationBody.implicitHeight + 32
                ColumnLayout {
                    id: durationBody
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6
                    Title { text: "Contract length" }
                    Muted {
                        Layout.fillWidth: true
                        text: insights.contracts?.averageDays != null ? Number(insights.contracts.averageDays).toFixed(1) + " days on average"
                            : insights.contracts ? "No recorded contract lengths in this period." : "Length analysis is unavailable on this service."
                    }
                    Repeater {
                        model: insights.contracts ? insights.lengths : []
                        ItemDelegate {
                            id: term
                            required property var modelData
                            readonly property int count: insights.contracts?.lengths[modelData.key] || 0
                            Layout.fillWidth: true
                            implicitHeight: 41
                            enabled: count > 0 && !insights.busy
                            Accessible.name: modelData.label + ", " + count + " contracts"
                            onClicked: insights.openLength(modelData.key)
                            background: Rectangle { color: term.hovered || term.visualFocus ? colors.overviewHover : colors.surface; radius: 5 }
                            contentItem: RowLayout {
                                TextLabel { Layout.preferredWidth: 68; text: term.modelData.label }
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 8
                                    radius: 4
                                    color: colors.whiteMetal
                                    Rectangle {
                                        height: parent.height; radius: parent.radius; color: colors.activeInk
                                        width: parent.width * term.count / Math.max(1, insights.contracts?.timedContracts || insights.totals?.starts || 0)
                                    }
                                }
                                TextLabel { Layout.preferredWidth: 24; horizontalAlignment: Text.AlignRight; text: term.count; font.features: colors.numericFeatures }
                            }
                        }
                    }
                    Muted { Layout.fillWidth: true; text: "Scheduled days on recorded contracts." }
                }
            }
            Card {
                Layout.preferredWidth: 360
                Layout.alignment: Qt.AlignTop
                Layout.preferredHeight: findings.implicitHeight + 32
                ColumnLayout {
                    id: findings
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8
                    Title { text: insights.offline ? "Reporting coverage" : "Review priorities" }
                    Muted {
                        Layout.fillWidth: true
                        text: insights.offline ? "Utilisation uses dates from the local rental ledger. Cancellation analytics requires the connected booking history."
                          : insights.idle?.length ? insights.idle.length + " available " + (insights.idle.length === 1 ? "vehicle has" : "vehicles have")
                                + " no recorded use or pickups. Review listings, rates and future reservations."
                          : insights.idle ? "Every available vehicle recorded use or a pickup in this period." : "Idle vehicle analysis is unavailable on this service."
                    }
                    StudioButton {
                        visible: !!insights.idle?.length
                        text: "Review these vehicles"
                        onClicked: insights.fleetRequested(insights.vehicleFilter, "available", true)
                    }
                    StudioButton {
                        visible: !insights.offline && (insights.totals?.cancellations || 0) > 0
                        text: "Review cancellations · " + (insights.totals?.cancellations || 0)
                        onClicked: insights.drill("cancelled", insights.report.start, insights.report.today, insights.vehicleFilter)
                    }
                    Muted {
                        Layout.fillWidth: true
                        text: (insights.totals?.occupiedDays || 0) + " of " + insights.period * (insights.totals?.registered || 0) + " registered vehicle-days had recorded use."
                    }
                }
            }
        }
        Card {
            visible: !!insights.totals
            Layout.preferredHeight: rankingBody.implicitHeight + 32
            ColumnLayout {
                id: rankingBody
                anchors.fill: parent
                anchors.margins: 16
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Title { Layout.fillWidth: true; text: "Vehicle performance" }
                    StudioComboBox {
                        Accessible.name: "Rank vehicles by"
                        Layout.preferredWidth: 142
                        model: ["Booked value", "Recorded use", insights.offline ? "Rental starts" : "Bookings"]
                        currentIndex: insights.rank
                        onActivated: insights.rank = currentIndex
                    }
                }
                Muted { Layout.fillWidth: true; text: insights.offline ? "Top 12 by selected measure. Share uses the total booked value." : "Share of booked contract value in the selected period." }
                Muted { visible: !insights.ranking.length; text: "No ranked vehicles in this period." }
                RowLayout {
                    visible: insights.ranking.length > 0
                    Layout.fillWidth: true
                    spacing: 6
                    Muted { Layout.fillWidth: true; Layout.leftMargin: 6; text: "Vehicle" }
                    Muted { Layout.preferredWidth: 96; horizontalAlignment: Text.AlignRight; text: "Booked value" }
                    Muted { Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; text: "Share" }
                    Muted { visible: insights.wide && !insights.offline && !!insights.prior; Layout.preferredWidth: 105; horizontalAlignment: Text.AlignRight; text: "Value change" }
                    Muted { Layout.preferredWidth: 104; horizontalAlignment: Text.AlignHCenter; text: insights.rank === 2 ? "Starts" : "Utilisation" }
                }
                Repeater {
                    model: insights.ranking
                    RowLayout {
                        id: ranked
                        required property var modelData
                        readonly property string share: insights.totals?.bookedValueCents
                            ? insights.percent(modelData.bookedValueCents * 100 / insights.totals.bookedValueCents) : "—"
                        readonly property real change: modelData.bookedValueCents - (modelData.previousBookedValueCents ?? 0)
                        readonly property string changeText: insights.signed(change) + insights.money(Math.abs(change))
                        Layout.fillWidth: true
                        spacing: 6
                        ItemDelegate {
                            id: vehicleLink
                            Layout.fillWidth: true
                            text: ranked.modelData.name
                            implicitHeight: 42
                            enabled: !insights.busy
                            Accessible.name: text + ", open fleet record"
                            ToolTip.visible: hovered && !insights.offline && !!insights.prior
                            ToolTip.text: "Booked value change · " + ranked.changeText
                            onClicked: insights.fleetRequested(ranked.modelData.id, "", false)
                            contentItem: TextLabel { text: vehicleLink.text; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold }
                            background: Rectangle { color: vehicleLink.hovered || vehicleLink.visualFocus ? colors.overviewHover : colors.surface; radius: 5 }
                        }
                        TextLabel { Layout.preferredWidth: 96; horizontalAlignment: Text.AlignRight; font.features: colors.numericFeatures; text: insights.money(ranked.modelData.bookedValueCents) }
                        Muted { Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; font.features: colors.numericFeatures; text: ranked.share }
                        Muted {
                            visible: insights.wide && !insights.offline && !!insights.prior
                            Layout.preferredWidth: 105
                            horizontalAlignment: Text.AlignRight
                            font.features: colors.numericFeatures
                            text: ranked.changeText
                        }
                        StudioButton {
                            Layout.preferredWidth: 104
                            font.features: colors.numericFeatures
                            text: insights.rank === 2 ? ranked.modelData.starts + " starts" : insights.percent(ranked.modelData.utilisationPercent)
                            Accessible.name: "Open rentals for " + ranked.modelData.name + ", " + text
                            enabled: !insights.busy
                            onClicked: insights.drill(insights.rank === 2 ? "all" : "usage", insights.report.start, insights.report.today, ranked.modelData.id)
                        }
                    }
                }
            }
        }
        FleetAvailabilityCard {
            visible: !insights.offline && !!insights.totals
            Layout.fillWidth: true
            busy: insights.busy
            vehicles: insights.vehicles.filter(vehicle => !insights.vehicleFilter || vehicle.id === insights.vehicleFilter)
            onFleetRequested: availability => insights.fleetRequested(insights.vehicleFilter, availability, false)
        }
    }
}
