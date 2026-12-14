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
    HoverHandler { enabled: command.enabled; cursorShape: Qt.PointingHandCursor }

    TextMetrics { id: labelMetrics; text: command.text; font: caption.font }
    background: Rectangle {
        radius: colors.controlRadius
        color: !command.enabled
            ? colors.disabledSurface
            : command.primaryCommand
              ? (command.down ? colors.cobaltPressed : command.hovered ? colors.cobaltHover : colors.cobaltAccent)
              : (command.down ? colors.feedbackPressed : command.hovered ? colors.overviewHover : colors.surface)
        border.color: command.visualFocus ? colors.overviewInk
            : command.primaryCommand && command.enabled ? colors.cobaltHover
            : command.hovered && command.enabled ? colors.inputBorder : colors.overviewRule
        border.width: command.visualFocus ? 2 : 1

        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 3
            color: "transparent"
            border.color: colors.whiteMetal
            visible: command.visualFocus && command.primaryCommand
        }
        Behavior on color {
            enabled: !motionPolicy.reducedMotion && command.enabled
            ColorAnimation {
                duration: command.down ? colors.pressFeedbackMs : colors.hoverFeedbackMs
                easing.type: Easing.OutCubic
            }
        }
    }
    contentItem: Text {
        id: caption
        text: command.text
        font.family: colors.shellFontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: !command.enabled ? colors.disabledInk
            : command.primaryCommand ? colors.whiteMetal : colors.overviewInk
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
