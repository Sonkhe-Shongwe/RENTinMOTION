import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    DesignTokens { id: colors }
    padding: 21

    background: Rectangle {
        color: colors.surface
        border.color: colors.overviewRule
        border.width: 1
        radius: 9
    }
    Overlay.modal: Rectangle { color: "#850F1110" }

    header: Item {
        implicitHeight: dialog.title === "" ? 0 : titleLabel.implicitHeight + 29
        visible: dialog.title !== ""

        Label {
            id: titleLabel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: dialog.leftPadding
            anchors.rightMargin: dialog.rightPadding
            anchors.topMargin: 13
            text: dialog.title
            color: colors.overviewInk
            font.family: colors.shellFontFamily
            font.pixelSize: dialog.width < 510 ? 26 : 32
            font.weight: Font.DemiBold
            font.letterSpacing: -0.8
            wrapMode: Text.WordWrap
            Accessible.role: Accessible.Heading
        }
        Rectangle {
            anchors.left: titleLabel.left
            anchors.right: titleLabel.right
            anchors.bottom: parent.bottom
            implicitHeight: 1
            color: colors.overviewRule
        }
    }
}
