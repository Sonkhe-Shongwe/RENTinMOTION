import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Shared presentation only. Each caller supplies its C++ verified read state;
// this component never calculates occupancy, performs SQL or issues a write.
Rectangle {
    id: card
    property string heading: ""
    property string summary: ""
    property bool snapshotAvailable: false
    property string metricObjectName: ""
    property string retryObjectName: ""
    property string retryLabel: "Retry read"
    signal retryRequested()

    DesignTokens { id: palette }
    Layout.fillWidth: true
    Layout.preferredHeight: snapshotAvailable ? 72 : 114
    color: "transparent"
    Rectangle { width: parent.width; height: 1; color: palette.overviewRule }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 5
        Label {
            Layout.fillWidth: true
            text: card.heading
            color: palette.overviewMuted
            font.weight: Font.DemiBold
            Accessible.name: text
        }
        Label {
            objectName: card.metricObjectName
            Layout.fillWidth: true
            text: card.summary
            color: palette.navy
            font.pixelSize: 18
            font.bold: true
            wrapMode: Text.WordWrap
            Accessible.name: text
        }
        StudioButton {
            objectName: card.retryObjectName
            text: card.retryLabel
            visible: !card.snapshotAvailable
            onClicked: card.retryRequested()
            Accessible.name: text
        }
    }
}
