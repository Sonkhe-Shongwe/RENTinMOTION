import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// R2 presentation only. C++ remains the source of fleet/rental values.
// Pinned, locally bundled Lucide SVG icons are used.
Rectangle {
    id: card
    property string metricLabel: ""
    property string value: ""
    // Formatting is a view-only concern. Preserve the underlying card.value
    // and its existing spoken name for native accessibility/API tests.
    readonly property string displayValue: card.value.startsWith("R ")
        ? "R " + card.value.slice(2).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
        : card.value
    property string note: ""
    property string metricIcon: ""
    property color accent: colors.teal
    property bool compact: false
    DesignTokens { id: colors }
    Layout.fillWidth: true
    Layout.minimumWidth: 170
    radius: 8
    color: colors.surface
    border.width: 1
    border.color: colors.cobaltBorder
    Accessible.role: Accessible.StaticText
    Accessible.name: metricLabel + ": " + value + ". " + note
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: card.compact ? 12 : 16
        anchors.rightMargin: 10
        anchors.topMargin: 5
        anchors.bottomMargin: 5
        spacing: 1
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Label {
                text: card.metricLabel.toUpperCase()
                color: colors.secondaryText
                font.family: colors.shellFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.45
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            R2LucideIcon {
                visible: card.width >= 200 && card.metricIcon !== ""
                iconName: card.metricIcon
                tone: "emerald"
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
            }
        }
        Label {
            objectName: "overviewMetricValue"
            text: card.displayValue
            color: card.accent
            font.family: colors.shellFontFamily
            font.pixelSize: card.value === "Unavailable" ? 14 : (card.displayValue.length > 10 ? (card.compact ? 24 : 28) : (card.compact ? 28 : 32))
            font.weight: Font.DemiBold
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
        Label {
            objectName: "overviewMetricNote"
            text: card.note
            color: colors.secondaryText
            font.family: colors.shellFontFamily
            font.pixelSize: card.compact ? 10 : 12
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
    }
}
