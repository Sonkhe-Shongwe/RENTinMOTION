import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ComboBox {
    id: picker
    DesignTokens { id: colors }
    implicitHeight: 44
    Layout.minimumHeight: 44
    hoverEnabled: true
    leftPadding: 12
    rightPadding: 34
    font.pixelSize: 13
    HoverHandler { enabled: picker.enabled; cursorShape: Qt.PointingHandCursor }
    indicator: SidebarGlyph {
        kind: picker.popup.visible ? "up" : "down"
        glyphColor: picker.enabled ? colors.overviewInk : colors.disabledInk
        width: 18
        height: 18
        x: picker.width - width - 10
        y: (picker.height - height) / 2
        Accessible.ignored: true
    }
    background: Rectangle {
        radius: colors.controlRadius
        color: !picker.enabled ? colors.disabledSurface
            : picker.down ? colors.overviewHover : colors.surface
        border.width: picker.activeFocus ? 2 : 1
        border.color: picker.activeFocus ? colors.overviewInk
            : picker.hovered ? colors.overviewMuted : colors.inputBorder
    }
}
