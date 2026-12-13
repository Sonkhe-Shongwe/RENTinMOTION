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
    implicitWidth: statusLabel.implicitWidth + 20
    implicitHeight: 24
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    radius: 3
    color: maintenance ? tokens.warningSurface : available && !retired ? tokens.cobaltSuccessSoft : tokens.quietSurface
    Accessible.role: Accessible.StaticText
    Accessible.name: statusText + " vehicle"
    Label {
        id: statusLabel
        anchors.centerIn: parent
        text: pill.statusText
        color: pill.maintenance ? tokens.cobaltWarning : pill.retired ? tokens.cobaltMuted : pill.available ? tokens.cobaltSuccess : tokens.cobaltAccent
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }
    DesignTokens { id: tokens }
}
