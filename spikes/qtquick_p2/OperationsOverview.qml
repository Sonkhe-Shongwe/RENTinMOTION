import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flickable {
    id: overview
    property var report: ({})
    property bool busy: false
    property int queueIndex: 0
    signal bookingsRequested(var filters)
    signal fleetRequested(string availability)
    readonly property var queueKeys: ["overdue", "pastPickup", "upcoming"]
    readonly property var queueNames: ["Overdue returns", "Missed pickups", "Upcoming pickups"]
    readonly property var activeQueue: report.queues?.[queueKeys[queueIndex]]
    readonly property var vehicles: report.vehicles || []
    readonly property var metricCounts: [vehicles.filter(vehicle => vehicle.availability === "onRent").length,
        ...queueKeys.map(key => report.queues?.[key]?.total ?? 0)]
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    DesignTokens { id: colors }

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
                ItemDelegate {
                    id: metric
                    required property int index
                    required property string modelData
                    readonly property int count: overview.metricCounts[index]
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    enabled: !overview.busy
                    Accessible.name: modelData + ", " + count
                    onClicked: overview.bookingsRequested({status: index === 0 ? "active" : overview.queueKeys[index - 1]})
                    background: Rectangle {
                        radius: colors.panelRadius
                        color: metric.hovered || metric.visualFocus ? colors.overviewHover : colors.surface
                        border.color: metric.visualFocus ? colors.overviewInk : colors.overviewRule
                    }
                    contentItem: ColumnLayout {
                        spacing: 4
                        Label { text: metric.modelData; color: colors.overviewInk; font.weight: Font.DemiBold }
                        Label {
                            text: metric.count
                            color: metric.count > 0 && (metric.index === 1 || metric.index === 2) ? colors.cobaltDanger : colors.overviewInk
                            font.pixelSize: 27; font.features: colors.numericFeatures; font.weight: Font.DemiBold
                        }
                        Detail {
                            Layout.fillWidth: true
                            text: ["Vehicles currently on rent", "Follow up on returns", "Confirm or release reservations", "Next seven days"][metric.index]
                        }
                    }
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
                        currentIndex: overview.queueIndex
                        model: overview.queueNames.map((name, index) => name + " · " + overview.metricCounts[index + 1])
                        onActivated: overview.queueIndex = currentIndex
                    }
                    Detail {
                        Layout.fillWidth: true
                        text: overview.activeQueue?.total ? ["Confirm vehicle location and arrange the return.",
                            "Confirm collection or release the reservation.", "Check availability and prepare the vehicle before pickup."][overview.queueIndex]
                            : "No records in this queue."
                    }
                    Repeater {
                        model: overview.activeQueue?.bookings || []
                        ItemDelegate {
                            id: queueRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 54
                            enabled: !overview.busy
                            Accessible.name: modelData.vehicleName + ", " + modelData.id
                            onClicked: overview.bookingsRequested({status: "all", q: modelData.id})
                            background: Rectangle {
                                radius: colors.controlRadius
                                color: queueRow.hovered || queueRow.visualFocus ? colors.overviewHover : colors.whiteMetal
                                border.color: queueRow.visualFocus ? colors.overviewInk : colors.overviewRule
                            }
                            contentItem: RowLayout {
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Label { Layout.fillWidth: true; text: queueRow.modelData.vehicleName; elide: Text.ElideRight; color: colors.overviewInk; font.weight: Font.DemiBold }
                                    Detail { text: queueRow.modelData.id + " · " + Qt.formatDate(new Date((overview.queueIndex === 0 ? queueRow.modelData.returnDue : queueRow.modelData.pickup) + "T12:00:00"), "d MMM yyyy") }
                                }
                                Detail { text: "›" }
                            }
                        }
                    }
                    StudioButton {
                        text: "Open queue"
                        enabled: !overview.busy && !!overview.activeQueue?.total
                        onClicked: overview.bookingsRequested({status: overview.queueKeys[overview.queueIndex]})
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
