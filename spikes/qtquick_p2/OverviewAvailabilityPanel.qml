import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Direction A: compact readiness readout. The authoritative C++ snapshot
// supplies the numerator, denominator and all due/contract summaries.
Rectangle {
    id: panel
    objectName: "overviewAvailabilityPanel"
    property int total: 0
    property int available: 0
    property int rented: 0
    property int retired: 0
    property int maintenance: 0
    property int carCount: 0
    property int motorcycleCount: 0
    property int dueToday: 0
    property int history: 0
    property string oldestOverdueId: ""
    property bool fleetSnapshotAvailable: true
    property bool rentalSnapshotAvailable: true
    property real bookedValue: 0
    property bool compact: false
    readonly property real availableShare: fleetSnapshotAvailable && total > 0
        ? Math.max(0, Math.min(1, available / total)) : 0
    readonly property int availablePercent: Math.round(100 * availableShare)
    Layout.fillWidth: true
    Layout.minimumWidth: 290
    radius: 10
    color: colors.surface
    border.width: 1
    border.color: colors.cobaltBorder
    Accessible.role: Accessible.StaticText
    Accessible.name: !fleetSnapshotAvailable ? "Fleet readiness unavailable" : "Fleet readiness: " + availablePercent + "%; " +
        available + " available, " + rented + " rented of " + total + (retired > 0 ? ", " + retired + " retired" : "") + (maintenance > 0 ? ", " + maintenance + " maintenance" : "")
    DesignTokens { id: colors }
    GridLayout {
        id: readinessGrid
        anchors.fill: parent
        anchors.margins: 10
        columns: panel.width < 900 ? 1 : 2
        rowSpacing: 5
        columnSpacing: 14
        // Explicit budgets avoid a Rectangle's zero implicit width
        // collapsing the operational snapshot beside a filling RowLayout.
        readonly property real usableWidth: Math.max(0, width - (columns === 2 ? columnSpacing : 0))
        readonly property real snapshotWidth: columns === 2 ? Math.round(usableWidth * 0.40) : usableWidth
        readonly property real readinessWidth: columns === 2 ? usableWidth - snapshotWidth : usableWidth
        RowLayout {
            objectName: "overviewReadinessContent"
            Layout.minimumWidth: readinessGrid.readinessWidth
            Layout.preferredWidth: readinessGrid.readinessWidth
            Layout.maximumWidth: readinessGrid.readinessWidth
            spacing: 10
            Item {
                Layout.preferredHeight: 66
                Layout.preferredWidth: 70
                Canvas {
                    id: availabilityRing
                    objectName: "overviewAvailabilityRing"
                    anchors.fill: parent
                    readonly property real share: panel.availableShare
                    onShareChanged: requestPaint()
                    Component.onCompleted: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        const radius = Math.min(width, height) / 2 - 6
                        ctx.lineWidth = 6
                        ctx.lineCap = "round"
                        ctx.strokeStyle = "#DCE0E5"
                        ctx.beginPath()
                        ctx.arc(width/2, height/2, radius, 0, 2 * Math.PI)
                        ctx.stroke()
                        if (share > 0) {
                            ctx.strokeStyle = "#176348"
                            ctx.beginPath()
                            ctx.arc(width/2, height/2, radius,
                                -Math.PI / 2, -Math.PI / 2 + share * 2 * Math.PI)
                            ctx.stroke()
                        }
                    }
                }
                Label {
                    objectName: "overviewAvailablePercent"
                    anchors.centerIn: parent
                    text: panel.fleetSnapshotAvailable ? panel.availablePercent + "%" : "—"
                    font.pixelSize: 19
                    font.family: colors.shellFontFamily
                    font.weight: Font.DemiBold
                    color: colors.cobaltSuccess
                    Accessible.name: panel.fleetSnapshotAvailable ? text + " of the fleet available" : "Fleet availability unavailable"
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Label {
                    text: "Fleet readiness"
                    color: colors.cobaltInk
                    font.family: colors.shellFontFamily
                    font.pixelSize: 16
                    font.letterSpacing: 0
                    font.weight: Font.DemiBold
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    radius: 5
                    color: "#DCE3EA"
                    clip: true
                    Row {
                        anchors.fill: parent
                        Rectangle { width: parent.width * panel.availableShare; height: parent.height; color: colors.cobaltSuccess }
                        Rectangle { width: panel.fleetSnapshotAvailable && panel.total > 0 ? parent.width * panel.rented / panel.total : 0; height: parent.height; color: colors.cobaltAccent }
                        Rectangle { width: panel.fleetSnapshotAvailable && panel.total > 0 ? parent.width * panel.maintenance / panel.total : 0; height: parent.height; color: colors.cobaltWarning }
                    }
                }
                Label {
                    text: panel.fleetSnapshotAvailable
                        ? panel.available + " available · " + panel.rented + " rented" +
                          (panel.retired > 0 ? " · " + panel.retired + " retired" : "") +
                          (panel.maintenance > 0 ? " · " + panel.maintenance + " maintenance" : "")
                        : "Fleet records unavailable"
                    font.pixelSize: 12
                    color: colors.cobaltInk
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
        Rectangle {
            objectName: "overviewOperationalSnapshot"
            Layout.minimumWidth: readinessGrid.snapshotWidth
            Layout.preferredWidth: readinessGrid.snapshotWidth
            Layout.maximumWidth: readinessGrid.snapshotWidth
            Layout.minimumHeight: snapshotContent.implicitHeight + 12
            Layout.preferredHeight: snapshotContent.implicitHeight + 12
            radius: 7
            color: "#F0F4F7"
            border.color: colors.cobaltBorder
            ColumnLayout {
                id: snapshotContent
                anchors.fill: parent
                anchors.margins: 6
                spacing: 2
            Label {
                objectName: "overviewSnapshotHeading"
                text: "Operational snapshot"
                color: colors.cobaltMuted
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.3
            }
            Label {
                objectName: "overviewSnapshotFleetCount"
                text: panel.fleetSnapshotAvailable
                    ? panel.carCount + " cars · " + panel.motorcycleCount + " motorcycles · " + panel.total + " total"
                    : "Fleet snapshot unavailable"
                color: colors.cobaltInk
                font.pixelSize: 11
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.fillWidth: true
                Label {
                    objectName: "overviewDueTodayText"
                    text: panel.rentalSnapshotAvailable ? "Due today: " + panel.dueToday : "Due data unavailable"
                    color: colors.cobaltInk
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                Label {
                    objectName: "overviewHistoryText"
                    text: panel.rentalSnapshotAvailable ? "Returned or archived: " + panel.history : ""
                    color: colors.cobaltInk
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
            Label {
                objectName: "overviewOldestOverdueText"
                text: !panel.rentalSnapshotAvailable ? "Rental snapshot is unavailable"
                    : panel.oldestOverdueId !== "" ? "Oldest overdue contract: " + panel.oldestOverdueId
                    : "No overdue returns need attention"
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: !panel.rentalSnapshotAvailable || panel.oldestOverdueId !== "" ? colors.cobaltWarning : colors.cobaltSuccess
                Layout.fillWidth: true
                elide: Text.ElideRight
                Accessible.name: text
            }
            }
        }
    }
}
