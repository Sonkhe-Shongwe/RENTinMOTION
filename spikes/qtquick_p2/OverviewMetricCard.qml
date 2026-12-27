import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: metric
    property string metricLabel: ""
    property string value: ""
    property string note: ""
    property string glyph: ""
    property bool compact: false
    property color accent: colors.overviewInk
    readonly property string displayValue: value.startsWith("R ")
        ? "R " + value.slice(2).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
        : value

    DesignTokens { id: colors }
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.minimumWidth: 0
    Layout.alignment: Qt.AlignTop
    spacing: 2
    Accessible.role: Accessible.StaticText
    Accessible.name: metricLabel + " " + displayValue + (note ? ". " + note : "")

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: colors.overviewRule }
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 6
        R2LucideIcon { visible: metric.glyph !== ""; iconName: metric.glyph || "clipboard-list"; tone: "graphite"; Layout.preferredWidth: 14; Layout.preferredHeight: 14 }
        Label {
            Layout.fillWidth: true
            text: metric.metricLabel
            color: colors.overviewMuted
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
    }
    Label {
        objectName: "overviewMetricValue"
        Layout.fillWidth: true
        text: metric.displayValue
        color: metric.accent
        font.pixelSize: metric.value === "Unavailable" ? 17
            : metric.value.startsWith("R ") ? (metric.compact ? 34 : 39)
            : (metric.compact ? 40 : 45)
        font.letterSpacing: metric.value === "Unavailable" ? 0 : -0.9
        font.features: colors.numericFeatures
        font.weight: Font.Medium
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 14
        elide: Text.ElideRight
    }
    Label {
        objectName: "overviewMetricNote"
        visible: text !== ""
        Layout.fillWidth: true
        Layout.bottomMargin: metric.compact ? 3 : 6
        text: metric.note
        color: colors.overviewMuted
        font.pixelSize: 11
        elide: Text.ElideRight
    }
}
