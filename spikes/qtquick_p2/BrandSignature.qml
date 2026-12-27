import QtQuick
import QtQuick.Layouts

Item {
    id: signature
    property bool sidebar: false
    readonly property bool assetReady: artwork.status === Image.Ready
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.preferredHeight: 32
    Accessible.ignored: true
    Image {
        id: artwork
        anchors.centerIn: parent
        width: Math.min(parent.width, signature.sidebar ? 190 : 440)
        height: parent.height
        source: signature.sidebar ? "qrc:/rim-brand/sidebar-signature.svg" : "qrc:/rim-brand/header-signature.svg"
        fillMode: Image.PreserveAspectFit
    }
}
