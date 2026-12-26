import QtQuick
import QtQuick.Controls
import QtQuick.Layouts


// Display status only; C++ remains responsible for the rental lifecycle.
Rectangle {
    id: pill
    property string statusValue: ""
    // Expose the actual rendered label to native accessibility/QA consumers.
    readonly property alias text: statusText.text
    readonly property bool activeRental: statusValue === "Active"
    DesignTokens { id: tokens }
    implicitWidth: badgeContent.implicitWidth + 18
    implicitHeight: 24
    radius: height / 2
    color: activeRental ? tokens.activeSurface : tokens.quietSurface
    Accessible.role: Accessible.StaticText
    Accessible.name: statusValue + " rental status"
    RowLayout {
        id: badgeContent
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Accessible.ignored: true
        Rectangle {
            implicitWidth: 5
            implicitHeight: 5
            radius: 2.5
            color: pill.activeRental ? tokens.activeDot : tokens.neutralDot
        }
        Label {
            id: statusText
            text: pill.statusValue
            color: pill.activeRental ? tokens.activeInk : tokens.overviewMuted
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
}
