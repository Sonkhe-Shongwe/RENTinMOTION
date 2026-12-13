import QtQuick

// Shared visual focus/selection state; no keyboard event interception.
// Keyboard focus (Navy) must remain separate from selected record (Mint/Teal).
Rectangle {
    id: frame
    objectName: "sharedFocusFrame"
    property bool keyboardFocused: false
    property bool selected: false
    property bool hovered: false
    property bool cobaltStyle: false
    property bool ruled: false
    property color idleSurface: colors.surface
    property int cornerRadius: 12
    readonly property int selectionFadeMs: motionPolicy.selectionFadeMs

    DesignTokens { id: colors }
    radius: cornerRadius
    color: selected ? (cobaltStyle ? colors.cobaltSelection : colors.mint) : hovered ? (cobaltStyle ? colors.canvas : colors.neutralHover) : idleSurface
    border.width: keyboardFocused ? colors.focusWidth :
                  selected ? colors.selectedWidth : ruled ? 0 : 1
    border.color: keyboardFocused ? (cobaltStyle ? colors.cobaltInk : colors.navy) :
                  selected ? (cobaltStyle ? colors.cobaltAccent : colors.teal) : (cobaltStyle ? colors.cobaltBorder : colors.border)
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: colors.overviewRule
        visible: frame.ruled && !frame.selected && !frame.keyboardFocused
    }
    // Only the selected surface tint may fade for 90ms in ordinary mode.
    // Navy keyboard focus border and ID changes are always instantaneous.
    // Reduced motion (or unknown OS preference) sets this duration to zero.
    Behavior on color {
        ColorAnimation { duration: frame.selectionFadeMs }
    }
}
