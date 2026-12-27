import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: overview
    property var report: ({})
    property bool busy: false
    property int queueIndex: -1
    signal bookingsRequested(var filters)
    signal fleetRequested(string availability)
    readonly property var queueKeys: ["overdue", "pastPickup", "upcoming"]
    readonly property var queueNames: ["Overdue returns", "Missed pickups", "Upcoming pickups"]
    readonly property var queueIcons: ["timer", "calendar-x-2", "calendar-clock"]
    readonly property int selectedQueue: queueIndex >= 0 ? queueIndex
        : Math.max(0, queueKeys.findIndex(key => (report.queues?.[key]?.total || 0) > 0))
    readonly property var activeQueue: report.queues?.[queueKeys[selectedQueue]]
    readonly property var vehicles: report.vehicles || []
    readonly property var metricCounts: [vehicles.filter(vehicle => vehicle.availability === "onRent").length,
        ...queueKeys.map(key => report.queues?.[key]?.total ?? 0)]
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    DesignTokens { id: colors }

    function timing(date) {
        const signedDays = Math.round((Date.parse(date) - Date.parse(report.today)) / 86400000)
        if (!Number.isFinite(signedDays)) return ""
        if (signedDays === 0) return "Today"
        const days = Math.abs(signedDays)
        return signedDays < 0 ? days + (days === 1 ? " day late" : " days late") : "In " + days + (days === 1 ? " day" : " days")
    }

    component Detail: Label { color: colors.overviewMuted; font.pixelSize: 13; wrapMode: Text.WordWrap }
    component SectionTitle: Label { color: colors.overviewInk; font.pixelSize: 19; font.weight: Font.DemiBold; Accessible.role: Accessible.Heading }

    ColumnLayout {
        id: body
        width: overview.width - 8
        spacing: 12
        Detail {
            Layout.fillWidth: true
            text: overview.report.today ? "As of " + Qt.formatDate(new Date(overview.report.today + "T12:00:00"), "d MMM yyyy") + " · SAST"
                                        : overview.busy ? "Loading current operations…" : "Refresh to load current operations."
        }
        GridLayout {
            visible: !!overview.report.summary
            Layout.fillWidth: true
            columns: overview.width >= 775 ? 4 : 2
            uniformCellWidths: true
            rowSpacing: 8
            columnSpacing: 8
            Repeater {
                model: ["Active rentals", ...overview.queueNames]
                DashboardMetric {
                    required property int index
                    required property string modelData
                    readonly property int count: overview.metricCounts[index]
                    text: modelData
                    value: String(count)
                    glyph: index === 0 ? "car-front" : overview.queueIcons[index - 1]
                    tone: !count ? "neutral" : ["active", "danger", "warning", "active"][index]
                    detail: ["Vehicles currently on rent", "Follow up on returns", "Confirm or release reservations", "Next seven days"][index]
                    enabled: !overview.busy
                    onClicked: overview.bookingsRequested({status: index === 0 ? "active" : overview.queueKeys[index - 1]})
                }
            }
        }
        GridLayout {
            visible: !!overview.report.summary
            Layout.fillWidth: true
            columns: overview.width >= 815 ? 2 : 1
            columnSpacing: 12
            rowSpacing: 12
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 600
                Layout.preferredHeight: queueBody.implicitHeight + 32
                Layout.alignment: Qt.AlignTop
                radius: colors.panelRadius
                color: colors.surface
                border.color: colors.overviewRule
                ColumnLayout {
                    id: queueBody
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8
                    SectionTitle { text: "Operations queue" }
                    StudioComboBox {
                        Layout.fillWidth: true
                        Accessible.name: "Operational alerts"
                        currentIndex: overview.selectedQueue
                        model: overview.queueNames.map((name, index) => name + " · " + overview.metricCounts[index + 1])
                        onActivated: overview.queueIndex = currentIndex
                    }
                    Detail {
                        Layout.fillWidth: true
                        text: overview.activeQueue?.total ? ["Confirm vehicle location and arrange the return.",
                            "Confirm collection or release the reservation.", "Check availability and prepare the vehicle before pickup."][overview.selectedQueue]
                            : "No records in this queue."
                    }
                    Repeater {
                        model: overview.activeQueue?.bookings || []
                        ItemDelegate {
                            id: queueRow
                            required property var modelData
                            readonly property string dueDate: overview.selectedQueue === 0 ? modelData.returnDue : modelData.pickup
                            readonly property string timingLabel: overview.timing(dueDate)
                            Layout.fillWidth: true
                            implicitHeight: 54
                            enabled: !overview.busy
                            Accessible.name: modelData.vehicleName + ", " + modelData.id + ", " + timingLabel
                            onClicked: overview.bookingsRequested({status: "all", q: modelData.id})
                            background: Rectangle {
                                radius: colors.controlRadius
                                color: queueRow.hovered || queueRow.visualFocus ? colors.overviewHover : colors.whiteMetal
                                border.color: queueRow.visualFocus ? colors.overviewInk : colors.overviewRule
                            }
                            contentItem: RowLayout {
                                R2LucideIcon { iconName: overview.queueIcons[overview.selectedQueue]; tone: "graphite"; Layout.preferredWidth: 16; Layout.preferredHeight: 16 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Label { Layout.fillWidth: true; text: queueRow.modelData.vehicleName; elide: Text.ElideRight; color: colors.overviewInk; font.weight: Font.DemiBold }
                                    Detail { text: queueRow.modelData.id + " · " + Qt.formatDate(new Date(queueRow.dueDate + "T12:00:00"), "d MMM yyyy") }
                                }
                                Label {
                                    visible: queueRow.timingLabel !== ""
                                    text: queueRow.timingLabel
                                    padding: 5
                                    color: [colors.cobaltDanger, colors.warningInk, colors.activeInk][overview.selectedQueue]
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    background: Rectangle {
                                        radius: colors.controlRadius
                                        color: [colors.dangerSoft, colors.warningSurface, colors.activeSurface][overview.selectedQueue]
                                    }
                                }
                                Detail { text: "›" }
                            }
                        }
                    }
                    StudioButton {
                        text: "Open queue"
                        enabled: !overview.busy && !!overview.activeQueue?.total
                        onClicked: overview.bookingsRequested({status: overview.queueKeys[overview.selectedQueue]})
                    }
                }
            }
            FleetAvailabilityCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 380
                Layout.alignment: Qt.AlignTop
                busy: overview.busy
                vehicles: overview.vehicles
                onFleetRequested: availability => overview.fleetRequested(availability)
            }
        }
    }
}
