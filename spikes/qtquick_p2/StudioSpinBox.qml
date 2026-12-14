import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SpinBox {
    id: stepper
    DesignTokens { id: colors }
    Layout.minimumHeight: 44
    hoverEnabled: true
    font.features: colors.numericFeatures

    component StepSurface: Rectangle {
        required property bool increment
        readonly property bool held: increment ? stepper.up.pressed : stepper.down.pressed
        readonly property bool over: increment ? stepper.up.hovered : stepper.down.hovered
        implicitWidth: 34
        implicitHeight: 34
        y: (stepper.height - height) / 2
        radius: 5
        color: !enabled ? colors.disabledSurface :
            held ? colors.feedbackPressed : over ? colors.overviewHover : colors.quietSurface
        HoverHandler { enabled: parent.enabled; cursorShape: Qt.PointingHandCursor }
        SidebarGlyph {
            anchors.centerIn: parent
            kind: parent.increment ? "add" : "minus"
            glyphColor: parent.enabled ? colors.overviewInk : colors.disabledInk
            width: 18
            height: 18
            Accessible.ignored: true
        }
    }

    up.indicator: StepSurface {
        increment: true
        x: stepper.mirrored ? 4 : stepper.width - width - 4
    }
    down.indicator: StepSurface {
        increment: false
        x: stepper.mirrored ? stepper.width - width - 4 : 4
    }

    background: Rectangle {
        implicitWidth: 140
        implicitHeight: 44
        radius: colors.controlRadius
        color: stepper.enabled ? colors.surface : colors.disabledSurface
        border.color: stepper.activeFocus ? colors.overviewInk : colors.inputBorder
        border.width: stepper.activeFocus ? 2 : 1
    }
}
