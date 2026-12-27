import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ItemDelegate {
    id: metric
    property string glyph: "clipboard-list"
    property string value: ""
    property string detail: ""
    property string priorLabel: ""
    property string tone: "neutral"
    property int direction: 0
    readonly property color accent: ({active: colors.activeInk, warning: colors.warningInk,
        danger: colors.cobaltDanger, success: colors.cobaltSuccess})[tone] || colors.overviewInk
    readonly property color tint: ({active: colors.activeSurface, warning: colors.warningSurface,
        danger: colors.dangerSoft, success: colors.cobaltSuccessSoft})[tone] || colors.whiteMetal
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.preferredHeight: body.implicitHeight + topPadding + bottomPadding
    padding: 11
    Accessible.name: text + ", " + value + ", "
        + (direction > 0 ? "Up " : direction < 0 ? "Down " : "") + detail + (priorLabel ? ", " + priorLabel : "")
    DesignTokens { id: colors }

    background: Rectangle {
        radius: colors.panelRadius
        color: metric.hovered || metric.visualFocus ? colors.overviewHover : colors.surface
        border.color: metric.visualFocus ? colors.overviewInk : colors.overviewRule
        border.width: metric.visualFocus ? 2 : 1
    }
    contentItem: ColumnLayout {
        id: body
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            spacing: 7
            Rectangle {
                Layout.preferredWidth: 25
                Layout.preferredHeight: 25
                radius: colors.controlRadius
                color: metric.tint
                R2LucideIcon { anchors.centerIn: parent; width: 15; height: 15; tone: "graphite"; iconName: metric.glyph }
                Accessible.ignored: true
            }
            Label {
                Layout.fillWidth: true
                text: metric.text
                elide: Text.ElideRight
                color: colors.overviewInk
                font.weight: Font.DemiBold
                font.pixelSize: 13
            }
            Label { text: "›"; color: colors.overviewMuted; Accessible.ignored: true }
        }
        Label {
            Layout.fillWidth: true
            text: metric.value
            color: metric.tone === "danger" || metric.tone === "warning" ? metric.accent : colors.overviewInk
            font.pixelSize: 25
            font.weight: Font.DemiBold
            font.features: colors.numericFeatures
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 16
            elide: Text.ElideRight
        }
        Label {
            Layout.fillWidth: true
            text: (metric.direction > 0 ? "↑ " : metric.direction < 0 ? "↓ " : "") + metric.detail
            wrapMode: Text.WordWrap
            color: metric.direction ? metric.accent : colors.overviewMuted
            font.pixelSize: 12
            font.features: colors.numericFeatures
        }
        Label {
            visible: metric.priorLabel !== ""
            Layout.fillWidth: true
            text: metric.priorLabel
            elide: Text.ElideRight
            color: colors.overviewMuted
            font.pixelSize: 11
            font.features: colors.numericFeatures
        }
    }
}
