import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    objectName: "overviewAvailabilityPanel"
    property bool compact: false
    property int total: 0
    property int available: 0
    property int cars: 0
    property int motorcycles: 0
    property int rented: 0
    property int retired: 0
    property int maintenance: 0
    property int dueToday: 0
    property int history: 0
    property int activeRentals: 0
    property string bookedValue: "Unavailable"
    property bool fleetSnapshotAvailable: true
    property bool rentalSnapshotAvailable: true
    readonly property real availableShare: fleetSnapshotAvailable && total > 0
        ? Math.min(1, Math.max(0, available / total)) : 0
    readonly property int availablePercent: Math.round(100 * availableShare)

    DesignTokens { id: colors }
    Layout.fillWidth: true
    spacing: compact ? 6 : 12

    Rectangle {
        id: feature
        objectName: "overviewReadinessContent"
        Layout.fillWidth: true
        implicitHeight: Math.max(panel.compact ? 144 : 176,
                                 featureContent.implicitHeight + (panel.compact ? 24 : 36))
        radius: 10
        border.color: colors.shellSelectedBorder
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: colors.materialLight }
            GradientStop { position: 1; color: colors.materialDark }
        }

        RowLayout {
            id: featureContent
            anchors.fill: parent
            anchors.margins: panel.compact ? 14 : 20
            spacing: panel.compact ? 12 : 20

            ColumnLayout {
                objectName: "overviewAvailableCard"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 3

                RowLayout {
                    spacing: 6
                    R2LucideIcon { iconName: "car-front"; tone: "inverse"; Layout.preferredWidth: 15; Layout.preferredHeight: 15 }
                    Label { text: "Available vehicles"; color: colors.inverseMuted; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
                Label {
                    objectName: "overviewMetricValue"
                    Layout.fillWidth: true
                    text: panel.fleetSnapshotAvailable ? String(panel.available) : "Unavailable"
                    color: colors.whiteMetal
                    font.features: colors.numericFeatures
                    font.pixelSize: panel.fleetSnapshotAvailable ? (panel.compact ? 49 : 61) : 19
                    font.letterSpacing: panel.fleetSnapshotAvailable ? -1.5 : 0
                    font.weight: Font.Medium
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 15
                    Accessible.name: panel.fleetSnapshotAvailable ? text + " available vehicles" : "Fleet records unavailable"
                }
                Label {
                    objectName: "overviewTotalCard"
                    Layout.fillWidth: true
                    visible: panel.fleetSnapshotAvailable
                    text: panel.total + " total  \u00b7  " + panel.rented + " rented"
                    color: colors.whiteMetal
                    font.features: colors.numericFeatures
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    Accessible.name: panel.total + " total vehicles, " + panel.rented + " currently rented"
                }
                Label {
                    objectName: "overviewVehicleComposition"
                    Layout.fillWidth: true
                    text: panel.fleetSnapshotAvailable
                        ? panel.cars + " cars \u00b7 " + panel.motorcycles + " motorcycles"
                          + (panel.maintenance > 0 ? "\n" + panel.maintenance + " in maintenance" : "")
                          + (panel.retired > 0 ? "\n" + panel.retired + " retired" : "")
                        : "Fleet records unavailable"
                    color: colors.inverseMuted
                    font.features: colors.numericFeatures
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: panel.compact ? 76 : 96
                color: colors.shellSelectedBorder
                Accessible.ignored: true
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: panel.compact ? 110 : 145
                spacing: 7

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: panel.compact ? 90 : 104
                    implicitHeight: implicitWidth

                    Canvas {
                        id: availabilityRing
                        objectName: "overviewAvailabilityTrack"
                        readonly property real fraction: panel.availableShare
                        anchors.fill: parent
                        Accessible.ignored: true
                        onFractionChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            const center = width / 2
                            const edge = center - 6
                            const start = -Math.PI / 2
                            const cycle = Math.PI * 2
                            ctx.clearRect(0, 0, width, height)
                            ctx.beginPath()
                            ctx.arc(center, center, edge - 6, 0, cycle)
                            ctx.lineWidth = 1
                            ctx.strokeStyle = "#39393E"
                            ctx.stroke()
                            ctx.beginPath()
                            ctx.arc(center, center, edge, 0, cycle)
                            ctx.lineWidth = 4
                            ctx.strokeStyle = "#505057"
                            ctx.stroke()
                            if (fraction > 0) {
                                ctx.beginPath()
                                ctx.arc(center, center, edge, start, start + cycle * fraction)
                                ctx.strokeStyle = colors.successDot
                                ctx.stroke()
                            }
                        }
                    }

                    Label {
                        objectName: "overviewAvailablePercent"
                        anchors.centerIn: parent
                        text: panel.fleetSnapshotAvailable ? panel.availablePercent + "%" : "\u2014"
                        color: colors.whiteMetal
                        font.features: colors.numericFeatures
                        font.pixelSize: panel.compact ? 24 : 29
                        font.letterSpacing: -0.7
                        font.weight: Font.Medium
                        Accessible.name: panel.fleetSnapshotAvailable
                            ? text + " of the fleet available" : "Fleet availability unavailable"
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Fleet readiness"
                    color: colors.inverseMuted
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }

    RowLayout {
        objectName: "overviewMetricGrid"
        Layout.fillWidth: true
        spacing: 16

        OverviewMetricCard {
            objectName: "overviewActiveCard"
            metricLabel: "Active rentals"
            glyph: "car-front"
            value: panel.rentalSnapshotAvailable ? String(panel.activeRentals) : "Unavailable"
            note: "Confirmed contracts"
            compact: panel.compact
        }
        OverviewMetricCard {
            objectName: "overviewValueCard"
            metricLabel: "Active booked value"
            glyph: "receipt-text"
            value: panel.rentalSnapshotAvailable && panel.bookedValue !== "Unavailable"
                ? "R " + panel.bookedValue : "Unavailable"
            compact: panel.compact
        }
    }

    RowLayout {
        objectName: "overviewOperationalSnapshot"
        Layout.fillWidth: true
        Layout.rightMargin: 5
        spacing: 8

        R2LucideIcon { iconName: "calendar-clock"; tone: "graphite"; Layout.preferredWidth: 14; Layout.preferredHeight: 14; visible: panel.rentalSnapshotAvailable }
        Label {
            objectName: "overviewDueTodayText"
            Layout.fillWidth: true
            text: panel.rentalSnapshotAvailable ? "Due today: " + panel.dueToday : "Due data unavailable"
            color: panel.rentalSnapshotAvailable && panel.dueToday > 0 ? colors.warningInk : colors.overviewInk
            font.features: colors.numericFeatures
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Label {
            objectName: "overviewHistoryText"
            visible: panel.rentalSnapshotAvailable
            text: "Returned or archived: " + panel.history
            color: colors.overviewMuted
            font.features: colors.numericFeatures
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
        }
    }

    Label {
        objectName: "overviewDemoDisclosure"
        Layout.fillWidth: true
        text: "Booked value reflects contract totals, not collected payments."
        color: colors.overviewMuted
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }
}
