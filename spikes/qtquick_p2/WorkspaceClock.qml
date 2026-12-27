import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: clock
    required property QtObject tokens
    property bool compact: false
    property int timeSize: 30
    property date displayNow: new Date()
    // Johannesburg is UTC+02:00 year-round. UTC fields avoid the device time zone.
    readonly property date sast: new Date(displayNow.getTime() + 2 * 60 * 60 * 1000)
    readonly property string clockTime: String(sast.getUTCHours()).padStart(2, "0")
        + ":" + String(sast.getUTCMinutes()).padStart(2, "0")
    readonly property date displayDate: new Date(sast.getUTCFullYear(), sast.getUTCMonth(), sast.getUTCDate(), 12)
    readonly property string longDate: Qt.formatDate(displayDate, "ddd, d MMM yyyy")

    objectName: "editorialSidebarClock"
    spacing: 1
    onVisibleChanged: if (visible) displayNow = new Date()

    Timer {
        interval: 1000
        repeat: true
        running: clock.visible
        onTriggered: {
            const now = new Date()
            if (Math.floor(now.getTime() / 60000) !== Math.floor(clock.displayNow.getTime() / 60000))
                clock.displayNow = now
        }
    }

    Label {
        Layout.alignment: clock.compact ? Qt.AlignHCenter : Qt.AlignLeft
        Layout.fillWidth: !clock.compact
        Layout.minimumWidth: 0
        text: clock.compact ? "SAST" : "SOUTH AFRICA · SAST"
        font.family: clock.tokens.shellFontFamily
        font.pixelSize: 9
        font.weight: Font.DemiBold
        font.letterSpacing: clock.compact ? 0.4 : 1.2
        color: clock.tokens.shellMuted
        elide: Text.ElideRight
        Accessible.ignored: true
    }
    RowLayout {
        Layout.alignment: clock.compact ? Qt.AlignHCenter : Qt.AlignLeft
        spacing: 0
        component ClockDigit: Label {
            font.family: clock.tokens.shellFontFamily
            font.features: clock.tokens.numericFeatures
            font.pixelSize: clock.timeSize
            font.weight: Font.DemiBold
            color: clock.tokens.shellText
            Accessible.ignored: true
        }
        ClockDigit { objectName: "editorialSidebarClockHour"; text: clock.clockTime.slice(0, 2) }
        ClockDigit { text: ":"; color: clock.tokens.shellMuted; font.weight: Font.Medium }
        ClockDigit { objectName: "editorialSidebarClockMinute"; text: clock.clockTime.slice(3) }
    }
    Label {
        Layout.alignment: clock.compact ? Qt.AlignHCenter : Qt.AlignLeft
        Layout.fillWidth: !clock.compact
        Layout.minimumWidth: 0
        objectName: "editorialSidebarClockDate"
        text: clock.compact ? Qt.formatDate(clock.displayDate, "d MMM\nyyyy") : clock.longDate
        horizontalAlignment: clock.compact ? Text.AlignHCenter : Text.AlignLeft
        color: clock.tokens.shellMuted
        font.family: clock.tokens.shellFontFamily
        font.pixelSize: clock.compact ? 10 : 11
        elide: clock.compact ? Text.ElideNone : Text.ElideRight
        Accessible.name: "South African time " + clock.clockTime + ", " + clock.longDate
    }
}
