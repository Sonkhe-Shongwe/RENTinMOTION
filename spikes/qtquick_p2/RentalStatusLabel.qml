import QtQuick
import QtQuick.Controls

// Display status only; C++ remains responsible for the rental lifecycle.
Rectangle {
    id: pill
    property string statusValue: ""
    readonly property bool activeRental: statusValue === "Active"
    readonly property bool returnedRental: statusValue === "Returned"
    DesignTokens { id: tokens }
    implicitWidth: caption.implicitWidth + 24
    implicitHeight: 26
    radius: 3
    color: activeRental ? tokens.cobaltSuccessSoft : tokens.quietSurface
    Accessible.role: Accessible.StaticText
    Accessible.name: statusValue + " rental status"
    Label {
        id: caption
        anchors.centerIn: parent
        text: pill.statusValue
        color: pill.activeRental ? tokens.cobaltSuccess :
               tokens.cobaltMuted
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }
}
