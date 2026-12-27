import QtQuick
import QtQuick.Controls

Rectangle {
    id: avatar
    required property QtObject tokens
    property string displayName: ""
    property int size: 46
    property bool announcesName: false
    readonly property string initials: displayName.trim().split(/\s+/).slice(0, 2)
        .map(word => Array.from(word)[0] || "").join("").toUpperCase()
    implicitWidth: size
    implicitHeight: size
    radius: tokens.controlRadius
    color: tokens.navSelected
    border.color: tokens.shellSelectedBorder
    Accessible.ignored: !announcesName
    Accessible.role: Accessible.StaticText
    Accessible.name: displayName

    Label {
        anchors.centerIn: parent
        text: avatar.initials
        color: avatar.tokens.shellText
        font.pixelSize: avatar.size < 40 ? 12 : 15
        font.weight: Font.DemiBold
        Accessible.ignored: true
    }
}
