import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: card
    property var vehicles: []
    property bool busy: false
    signal fleetRequested(string status)
    readonly property var statuses: ["available", "onRent", "reserved", "outOfService"]
    readonly property var names: ["Available", "On rent", "Reserved", "Out of service"]
    readonly property var totals: statuses.map(status => vehicles.filter(vehicle => vehicle.availability === status).length)
    readonly property var accents: [colors.cobaltSuccess, colors.activeInk, colors.cobaltWarning, colors.cobaltMuted]
    color: colors.surface
    radius: colors.panelRadius
    border.color: colors.overviewRule
    implicitHeight: body.implicitHeight + 32
    DesignTokens { id: colors }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8
        RowLayout {
            spacing: 7
            R2LucideIcon { iconName: "car-front"; tone: "graphite"; Layout.preferredWidth: 17; Layout.preferredHeight: 17 }
            Label { text: "Fleet availability"; color: colors.overviewInk; font.pixelSize: 19; font.weight: Font.DemiBold; Accessible.role: Accessible.Heading }
        }
        RowLayout {
            spacing: 8
            Label { text: card.totals[0]; color: colors.overviewInk; font.pixelSize: 28; font.features: colors.numericFeatures; font.weight: Font.DemiBold }
            Label { text: "of " + card.vehicles.length + " available now"; color: colors.overviewMuted }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            spacing: 3
            visible: card.vehicles.length > 0
            Accessible.ignored: true
            Repeater {
                model: card.totals
                Rectangle {
                    required property int index
                    required property int modelData
                    visible: modelData > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: modelData * 20
                    radius: 3
                    color: card.accents[index]
                }
            }
        }
        Repeater {
            model: card.names
            ItemDelegate {
                id: row
                required property int index
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: 44
                enabled: !card.busy
                Accessible.name: modelData + ", " + card.totals[index] + " vehicles"
                onClicked: card.fleetRequested(card.statuses[index])
                background: Rectangle {
                    radius: colors.controlRadius
                    color: row.hovered || row.visualFocus ? colors.overviewHover : colors.surface
                    border.color: row.visualFocus ? colors.overviewInk : "transparent"
                }
                contentItem: RowLayout {
                    spacing: 8
                    Rectangle { width: 8; height: 8; radius: 2; color: card.accents[row.index] }
                    Label { Layout.fillWidth: true; text: row.modelData; color: colors.overviewInk }
                    Label { text: card.totals[row.index]; color: colors.overviewInk; font.weight: Font.DemiBold; font.features: colors.numericFeatures }
                    Label { text: "›"; color: colors.overviewMuted }
                }
            }
        }
    }
}
