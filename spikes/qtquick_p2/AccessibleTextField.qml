import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// No custom key handlers: cursor, Tab and selection remain Qt-native.
TextField {
    id: field
    property string fieldPurpose: ""
    property string leadingIcon: ""
    property string shortcutHint: ""
    property bool cobaltStyle: false
    activeFocusOnTab: true
    Layout.minimumHeight: 44
    hoverEnabled: true
    leftPadding: leadingIcon === "" ? 12 : 37
    // Basic TextField's default implicitWidth depends on rightPadding.
    // The optional shortcut is width-dependent, so size the implicit field
    // independently of its conditional badge. The assigned width can then
    // govern visibility and editing padding without a layout feedback loop.
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            contentWidth + leftPadding + 12)
    rightPadding: shortcut.visible ? shortcut.implicitWidth + 22 : 12
    font.pixelSize: 13
    color: enabled ? fieldTokens.overviewInk : fieldTokens.disabledInk
    selectionColor: fieldTokens.cobaltAccent
    selectedTextColor: fieldTokens.whiteMetal
    DesignTokens { id: fieldTokens }
    // Do not inherit the platform's often very pale placeholder palette.
    // Keep disabled fields visually distinct; no change to editable text.
    placeholderTextColor: enabled ? fieldTokens.secondaryText : fieldTokens.disabledInk
    background: Rectangle {
        radius: fieldTokens.controlRadius
        color: field.enabled ? fieldTokens.surface : fieldTokens.disabledSurface
        border.color: field.activeFocus ? fieldTokens.overviewInk
            : field.hovered && field.enabled ? fieldTokens.overviewMuted : fieldTokens.inputBorder
        border.width: field.activeFocus ? 2 : 1

        SidebarGlyph {
            kind: field.leadingIcon
            glyphColor: fieldTokens.overviewMuted
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            visible: field.leadingIcon !== ""
            Accessible.ignored: true
        }

        Label {
            id: shortcut
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: field.shortcutHint
            visible: text !== "" && !field.activeFocus && field.width > 265
            color: fieldTokens.overviewMuted
            font.pixelSize: 11
            font.weight: Font.Medium
            leftPadding: 6
            rightPadding: 6
            topPadding: 2
            bottomPadding: 2
            background: Rectangle {
                radius: 4
                color: fieldTokens.quietSurface
                border.color: fieldTokens.overviewRule
            }
            Accessible.ignored: true
        }
    }
    Accessible.name: fieldPurpose
}
