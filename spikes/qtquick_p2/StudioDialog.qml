import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    DesignTokens { id: colors }
    padding: 24
    font.family: colors.shellFontFamily
    font.pixelSize: 13

    background: Rectangle {
        color: colors.surface
        border.color: colors.overviewRule
        border.width: 1
        radius: colors.panelRadius
    }
    Overlay.modal: Rectangle { color: "#850C0C0E" }

    header: Item {
        objectName: "studioDialogTitleHeader"
        implicitHeight: dialog.title === "" ? 0 : titleLabel.implicitHeight + 30
        visible: dialog.title !== ""

        Label {
            id: titleLabel
            objectName: "studioDialogTitleLabel"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: dialog.leftPadding
            anchors.rightMargin: dialog.rightPadding
            anchors.topMargin: 16
            text: dialog.title
            color: colors.overviewInk
            font.family: colors.shellFontFamily
            font.pixelSize: dialog.width < 510 ? 25 : 29
            font.weight: Font.DemiBold
            font.letterSpacing: -0.65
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
