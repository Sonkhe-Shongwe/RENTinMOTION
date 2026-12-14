import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// All counts and the corresponding denominator come from the C++ snapshot.
ColumnLayout {
    id: panel
    objectName: "overviewAvailabilityPanel"
    property int total: 0
    property int available: 0
    property int rented: 0
    property int retired: 0
    property int maintenance: 0
    property int dueToday: 0
    property int history: 0
    property bool fleetSnapshotAvailable: true
    property bool rentalSnapshotAvailable: true
    readonly property real availableShare: share(available)
    readonly property int availablePercent: Math.round(100 * availableShare)

    function share(count) {
        return fleetSnapshotAvailable && total > 0 ? Math.min(1, Math.max(0, count / total)) : 0
    }

    DesignTokens { id: colors }
    Layout.fillWidth: true
    spacing: 5

    ColumnLayout {
        objectName: "overviewReadinessContent"
        Layout.fillWidth: true
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Label {
                text: "Fleet readiness"
                color: colors.overviewInk
                font.pixelSize: 13
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            Label {
                objectName: "overviewAvailablePercent"
                text: panel.fleetSnapshotAvailable ? panel.availablePercent + "%" : "Unavailable"
                color: colors.overviewInk
                font.features: colors.numericFeatures
                font.weight: Font.DemiBold
                font.pixelSize: 12
                Accessible.name: panel.fleetSnapshotAvailable
                    ? text + " of the fleet available" : "Fleet availability unavailable"
            }
        }
        Rectangle {
            objectName: "overviewAvailabilityTrack"
            Layout.fillWidth: true
            implicitHeight: 5
            radius: 2.5
            color: colors.overviewRule
            clip: true
            Accessible.ignored: true
            Row {
                anchors.fill: parent
                Rectangle { width: parent.width * panel.availableShare; height: parent.height; radius: 2.5; color: colors.successDot }
                Rectangle { width: parent.width * panel.share(panel.rented); height: parent.height; color: colors.activeDot }
                Rectangle { width: parent.width * panel.share(panel.maintenance); height: parent.height; color: colors.warningDot }
            }
        }
        Label {
            Layout.fillWidth: true
            text: panel.fleetSnapshotAvailable
                ? panel.rented + " rented" +
                  (panel.maintenance > 0 ? " · " + panel.maintenance + " in maintenance" : "") +
                  (panel.retired > 0 ? " · " + panel.retired + " retired" : "")
                : "Fleet records unavailable"
            color: colors.overviewMuted
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }
    RowLayout {
        objectName: "overviewOperationalSnapshot"
        Layout.fillWidth: true
        spacing: 8
        Label {
            objectName: "overviewDueTodayText"
            text: panel.rentalSnapshotAvailable ? "Due today: " + panel.dueToday : "Due data unavailable"
            color: colors.overviewInk
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Label {
            objectName: "overviewHistoryText"
            visible: panel.rentalSnapshotAvailable
            text: "Returned or archived: " + panel.history
            color: colors.overviewMuted
            font.pixelSize: 12
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            wrapMode: Text.WordWrap
        }
    }
}
