import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    id: command
    property bool primaryCommand: false
    property int baseWidth: 92
    readonly property real requiredCommandWidth: Math.max(baseWidth, Math.ceil(labelMetrics.advanceWidth) + 28)
    DesignTokens { id: colors }

    implicitHeight: 44
    implicitWidth: requiredCommandWidth
    Layout.minimumWidth: requiredCommandWidth
    hoverEnabled: true
    activeFocusOnTab: true
    padding: 11

    TextMetrics { id: labelMetrics; text: command.text; font: caption.font }
    background: Rectangle {
        radius: 5
        color: !command.enabled
            ? colors.disabledSurface
            : command.primaryCommand
              ? (command.down ? colors.cobaltPressed : command.hovered ? colors.cobaltHover : colors.cobaltAccent)
              : (command.down ? colors.cobaltSelection : command.hovered ? colors.overviewHover : "transparent")
        border.color: command.activeFocus ? colors.overviewInk : colors.overviewRule
        border.width: command.activeFocus ? 2 : command.primaryCommand && command.enabled ? 0 : 1

        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 3
            color: "transparent"
            border.color: colors.overviewPaper
            visible: command.activeFocus && command.primaryCommand
        }
        Behavior on color {
            enabled: !motionPolicy.reducedMotion && command.enabled
            ColorAnimation { duration: 110; easing.type: Easing.OutCubic }
        }
    }
    contentItem: Text {
        id: caption
        text: command.text
        font.family: colors.shellFontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: !command.enabled ? colors.disabledInk
            : command.primaryCommand ? colors.overviewPaper : colors.overviewInk
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
