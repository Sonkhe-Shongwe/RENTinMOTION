import QtQuick
import QtQuick.Controls

// Shared styling for permanent deletion actions.
Button {
    id: control
    property bool quiet: false
    hoverEnabled: true
    activeFocusOnTab: true
    HoverHandler { enabled: control.enabled; cursorShape: Qt.PointingHandCursor }
    implicitHeight: 44
    // Keep the press state distinct from hover, including with reduced motion.
    readonly property int hoverFeedbackMs: motionPolicy.reducedMotion ? 0 : colors.hoverFeedbackMs
    readonly property int pressFeedbackMs: motionPolicy.reducedMotion ? 0 : colors.pressFeedbackMs
    readonly property color feedbackSurface: !control.enabled ? colors.disabledSurface :
        control.quiet ? (control.down || control.hovered ? colors.dangerSoft : colors.surface) :
        control.down ? colors.dangerPressed :
        control.hovered ? colors.dangerHover : colors.danger
    background: Rectangle {
        objectName: "destructiveActionFeedbackSurface"
        radius: colors.controlRadius
        color: control.feedbackSurface
        border.width: control.visualFocus ? 2 : control.quiet ? 1 : 0
        border.color: control.visualFocus ? colors.navy : colors.overviewRule
        // Reduced motion and disabled commands snap without a cosmetic delay.
        Behavior on color {
            enabled: !motionPolicy.reducedMotion && control.enabled
            ColorAnimation {
                duration: control.down ? control.pressFeedbackMs : control.hoverFeedbackMs
                easing.type: Easing.OutCubic
            }
        }
    }
    contentItem: Text {
        text: control.text
        color: !control.enabled ? colors.disabledInk : control.quiet ? colors.cobaltDanger : "#FFFFFF"
        font.pixelSize: 13
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    DesignTokens { id: colors }
}
