import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: chart
    property var points: []
    property real ceiling: 1
    property int plotHeight: 216
    property bool compare: false
    property int selected: -1
    property var axisText: value => String(value)
    readonly property real graphWidth: plot.width
    signal pointSelected(int index)
    spacing: 8
    DesignTokens { id: colors }

    Item {
        Layout.preferredWidth: 66
        Layout.preferredHeight: plot.implicitHeight
        Repeater {
            model: [1, .75, .5, .25, 0]
            Label {
                required property real modelData
                anchors.right: parent.right
                y: 8 + (parent.height - 36) * (1 - modelData) - height / 2
                text: chart.axisText(chart.ceiling * modelData)
                color: colors.overviewMuted
                font.pixelSize: 11
                font.features: colors.numericFeatures
            }
        }
    }
    Rectangle {
        id: plot
        Layout.fillWidth: true
        implicitHeight: chart.plotHeight
        color: colors.whiteMetal
        border.color: colors.overviewRule
        radius: colors.controlRadius

        Canvas {
            id: graph
            anchors.fill: parent
            anchors.margins: 8
            anchors.bottomMargin: 28
            Accessible.ignored: true
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Connections {
                target: chart
                function onPointsChanged() { graph.requestPaint() }
                function onCeilingChanged() { graph.requestPaint() }
                function onCompareChanged() { graph.requestPaint() }
            }
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const top = 4, bottom = height - 4
                ctx.lineWidth = 1
                ctx.strokeStyle = colors.overviewRule
                for (let i = 0; i <= 4; ++i) {
                    const y = top + (bottom - top) * i / 4
                    ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke()
                }
                const points = chart.points
                if (!points.length) return
                const x = index => (index + .5) * width / points.length
                const y = value => bottom - (bottom - top) * value / chart.ceiling
                function draw(key, ink, dashed) {
                    ctx.strokeStyle = ink
                    ctx.fillStyle = ink
                    ctx.lineWidth = dashed ? 1.5 : 2.6
                    ctx.setLineDash(dashed ? [5, 4] : [])
                    ctx.beginPath(); ctx.moveTo(x(0), y(points[0][key]))
                    for (let i = 1; i < points.length; ++i) ctx.lineTo(x(i), y(points[i][key]))
                    ctx.stroke()
                    if (!dashed) {
                        for (let i = 0; i < points.length; ++i) {
                            ctx.beginPath(); ctx.arc(x(i), y(points[i][key]), 3, 0, Math.PI * 2); ctx.fill()
                        }
                    }
                }
                if (chart.compare) draw("previous", colors.overviewMuted, true)
                draw("value", colors.activeInk, false)
            }
        }
        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 0
            Repeater {
                model: chart.points
                ItemDelegate {
                    id: point
                    required property int index
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    padding: 0
                    Accessible.name: modelData.detail
                    ToolTip.visible: hovered
                    ToolTip.text: modelData.detail
                    onClicked: chart.pointSelected(index)
                    background: Rectangle {
                        color: "transparent"
                        border.width: 1
                        border.color: point.visualFocus ? colors.overviewInk : "transparent"
                        radius: 4
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: parent.height - 18
                            width: 1
                            color: colors.activeInk
                            opacity: .38
                            visible: point.index === chart.selected || point.hovered
                        }
                    }
                    contentItem: Item {
                        Label {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            visible: width >= 43 || point.index % 2 === 0 || point.index === chart.points.length - 1
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            color: colors.overviewMuted
                            font.pixelSize: 11
                            text: point.modelData.label
                        }
                    }
                }
            }
        }
    }
}
