import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Read-only available-vehicle teaser. Vehicle IDs, names and rates arrive
// from the unfiltered C++ fleet snapshot, not Fleet's transient search proxy.
Button {
    id: card
    property string vehicleId: ""
    property string vehicleName: ""
    property string vehicleType: "Car"
    property real dailyRate: 0
    property string dailyRateText: Number(dailyRate).toFixed(2)
    property int photoRevision: 0
    property bool hasPhoto: false
    property bool compact: false
    signal selected(string id)
    objectName: "editorialReadyVehicle"
    Layout.fillWidth: true
    Layout.minimumHeight: compact ? 57 : 66
    DesignTokens { id: colors }
    padding: 0
    hoverEnabled: true
    HoverHandler { enabled: card.enabled; cursorShape: Qt.PointingHandCursor }
    activeFocusOnTab: true
    Accessible.name: "View available " + vehicleName + ", " + vehicleId +
                     ", rate R " + dailyRateText + " per day"
    Accessible.description: "Open the real Fleet view and select this vehicle"
    onClicked: selected(vehicleId)
    background: Rectangle {
        color: card.down ? colors.feedbackPressed : card.hovered ? colors.overviewHover : "transparent"
        border.color: colors.overviewInk
        border.width: card.visualFocus ? 2 : 0
        Behavior on color {
            enabled: !motionPolicy.reducedMotion
            ColorAnimation { duration: card.down ? colors.pressFeedbackMs : colors.hoverFeedbackMs; easing.type: Easing.OutCubic }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: colors.overviewRule
            visible: !card.visualFocus
        }
    }
    contentItem: RowLayout {
        spacing: 12
        Rectangle {
            Layout.preferredWidth: card.compact ? 74 : 89
            Layout.preferredHeight: card.compact ? 43 : 52
            color: colors.grandTourPhotoMatte
            clip: true
            Image {
                id: photo
                anchors.fill: parent
                source: card.hasPhoto
                    ? "image://fleetphotos/" + card.vehicleId +
                      "?v=" + card.photoRevision : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                visible: card.hasPhoto && status === Image.Ready
                Accessible.ignored: true
            }
            VehicleSilhouette {
                anchors.centerIn: parent
                scale: card.compact ? 0.43 : 0.54
                vehicleType: card.vehicleType
                visible: !photo.visible
            }
            Label {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: 2
                visible: photo.visible
                text: "Reference"
                font.pixelSize: 8
                font.weight: Font.Medium
                color: colors.overviewInk
                padding: 2
                background: Rectangle { radius: 3; color: colors.whiteMetal }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label {
                text: card.vehicleName
                color: colors.overviewInk
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Label {
                text: card.vehicleId + "  ·  Available"
                color: colors.overviewMuted
                font.pixelSize: 11
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
        Label {
            text: "R " + card.dailyRateText + " / day"
            color: colors.overviewInk
            font.features: colors.numericFeatures
            font.weight: Font.Medium
            font.pixelSize: 11
            elide: Text.ElideRight
            Layout.maximumWidth: card.width * 0.35
        }
        SidebarGlyph {
            objectName: "overviewReadyChevron"
            kind: "right"
            glyphColor: colors.overviewMuted
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            Layout.alignment: Qt.AlignVCenter
            Accessible.ignored: true
        }
    }
}
