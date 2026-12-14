import QtQuick

// Keep the hit area and geometry constant across pointer and keyboard states.
Rectangle {
    id: frame
    objectName: "sharedFocusFrame"
    property bool keyboardFocused: false
    property bool selected: false
    property bool hovered: false
    property bool pressed: false
    property bool cobaltStyle: false
    property bool ruled: false
    property bool selectionMarker: ruled
    property color idleSurface: colors.surface
    property int cornerRadius: 12
    readonly property int selectionFadeMs: motionPolicy.selectionFadeMs

    DesignTokens { id: colors }
    radius: cornerRadius
    color: pressed ? (selected ? colors.selectionPressed : colors.feedbackPressed)
        : selected ? (hovered ? colors.selectionHover : colors.selectionSurface)
        : hovered ? colors.overviewHover : idleSurface
    border.width: frame.selected || !frame.ruled ? 1 : 0
    border.color: frame.selected ? colors.selectionEdge : colors.overviewRule
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: frame.selected ? colors.selectionEdge : colors.overviewRule
        visible: frame.ruled && !frame.selected
    }
    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.min(20, parent.height - 8)
        radius: 1
        color: colors.selectionInk
        visible: frame.selected && frame.selectionMarker
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: frame.cornerRadius
        color: "transparent"
        border.width: 2
        border.color: colors.overviewInk
        visible: frame.keyboardFocused
        z: 1
    }
    Behavior on color {
        enabled: !motionPolicy.reducedMotion
        ColorAnimation {
            duration: frame.pressed ? colors.pressFeedbackMs : colors.hoverFeedbackMs
            easing.type: Easing.OutCubic
        }
    }
}
