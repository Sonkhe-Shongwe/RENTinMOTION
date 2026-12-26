import QtQuick
import QtQuick.Controls

import QtQuick.Layouts

// A readable, non-interactive status chip derived from the existing C++ flag.
Rectangle {
    id: pill
    property bool available: false
    property bool retired: false
    property bool maintenance: false
    readonly property string statusText: retired ? "Retired" : maintenance ? "Maintenance" : available ? "Available" : "Rented"
    readonly property color statusInk: retired ? tokens.overviewMuted : maintenance ? tokens.warningInk
        : available ? tokens.cobaltSuccess : tokens.activeInk
    readonly property color statusDot: retired ? tokens.neutralDot : maintenance ? tokens.warningDot
        : available ? tokens.successDot : tokens.activeDot
    implicitWidth: badgeContent.implicitWidth + 18
    implicitHeight: 24
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    radius: height / 2
    color: retired ? tokens.quietSurface : maintenance ? tokens.warningSurface
        : available ? tokens.cobaltSuccessSoft : tokens.activeSurface
    Accessible.role: Accessible.StaticText
    Accessible.name: statusText + " vehicle"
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
            color: pill.statusDot
        }
        Label {
            text: pill.statusText
            color: pill.statusInk
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
    DesignTokens { id: tokens }
}
