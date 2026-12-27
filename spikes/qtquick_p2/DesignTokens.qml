import QtQuick

QtObject {
    readonly property color whiteMetal: "#FAFAFB"
    readonly property color metalEdge: "#D0D0D6"
    readonly property color inverseMuted: "#BCBCC5"
    readonly property color materialLight: "#27272B"
    readonly property color materialDark: "#171719"
    readonly property color photoLabel: "#E617171A"
    readonly property color successDot: "#2A8A58"
    readonly property color activeInk: "#275480"
    readonly property color activeSurface: "#E6EEF8"
    readonly property color activeDot: "#4382B9"
    readonly property color warningDot: "#C78326"
    readonly property color warningOnDark: "#FFC473"
    readonly property color neutralDot: "#777781"
    readonly property var numericFeatures: ({ "tnum": 1, "lnum": 1 })
    readonly property real cataloguePhotoRatio: 16 / 9
    readonly property int registerStatusWidth: 100
    readonly property int registerAmountWidth: 112
    readonly property int controlRadius: 7
    readonly property int imageRadius: 5
    readonly property int panelRadius: 12
    // Shared paper, ink, rules and navigation feedback.
    readonly property color overviewPaper: "#F5F5F6"
    readonly property color overviewInk: "#18181B"
    readonly property color overviewMuted: "#5C5D65"
    readonly property color overviewRule: "#DCDCE1"
    readonly property color overviewHover: "#EEEFF1"
    readonly property color feedbackPressed: "#DDDDE2"
    readonly property color selectionSurface: "#ECECEF"
    readonly property color selectionHover: "#E5E5E9"
    readonly property color selectionPressed: "#DADAE0"
    readonly property color selectionEdge: "#A3A4AD"
    readonly property color selectionInk: "#31323A"
    readonly property color overviewGraphite: "#18181B"
    readonly property string overviewMono: Qt.platform.os === "windows" ? "Cascadia Mono" : "monospace"
    readonly property color navSelected: "#242427"
    readonly property color navHover: "#1D1D20"
    readonly property color navPressed: "#303034"
    readonly property color navFocus: "#F7F7F8"
    readonly property color navy: "#242427"
    readonly property color teal: "#285E46"
    readonly property color canvas: "#F5F5F6"
    // Graphite stages for reference media and review.
    readonly property color grandTourNavy: "#18181B"
    readonly property color grandTourPhotoMatte: "#DBDBDF"
    readonly property color surface: "#FFFFFF"
    readonly property color ice: "#EBEBEE"
    readonly property color mint: "#E6F1EA"
    readonly property color ink: "#5C5D65"
    readonly property color border: "#DEDEE3"
    readonly property color rented: "#2D527C"
    readonly property color sidebarSelected: "#EAEBEF"
    readonly property color quietSurface: "#EEEFF1"
    readonly property color pageHeading: "#18181B"
    readonly property color secondaryText: "#5C5D65"
    // Default field edge; focus uses the stronger ink role.
    readonly property color inputBorder: "#B8B8C0"
    // Roles shared by the existing native controls.
    readonly property color cobaltInk: "#18181B"
    readonly property color cobaltMuted: "#5C5D65"
    readonly property color cobaltBorder: "#DCDCE1"
    readonly property color cobaltAccent: "#18181B"
    readonly property color cobaltHover: "#333339"
    readonly property color cobaltPressed: "#0C0C0E"
    readonly property color cobaltSelection: "#E8E8EC"
    readonly property color cobaltMatte: "#242427"
    readonly property color cobaltSuccess: "#1A613F"
    readonly property color cobaltSuccessSoft: "#E4F1E8"
    readonly property color cobaltDanger: "#922B37"
    readonly property color cobaltWarning: "#85510E"
    readonly property color cobaltDisabled: "#E9E9ED"
    // Sidebar colours.
    readonly property color shell: "#0C0C0E"
    readonly property color shellText: "#F4F4F6"
    readonly property color shellMuted: "#B6B6BE"
    readonly property color shellBorder: "#29292D"
    readonly property color shellUtility: "#19191D"
    readonly property color shellHover: "#1D1D20"
    readonly property color shellSelected: "#27272B"
    readonly property color shellSelectedInk: "#F7F7F8"
    readonly property color shellSelectedBorder: "#404046"
    readonly property color shellFocus: "#FFFFFF"
    readonly property color shellAction: "#303034"
    readonly property color shellActionHover: "#434349"
    // M2 shared feedback: no geometric movement, no change to focus borders.
    readonly property color shellActionPressed: "#202023"
    readonly property color shellNavPressed: "#303034"
    readonly property color shellSelectedPressed: "#36363B"
    readonly property int hoverFeedbackMs: 130
    readonly property int pressFeedbackMs: 75
    readonly property int scrollFeedbackMs: 160
    readonly property int inspectorArrivalMs: 190
    readonly property int scrollDeceleration: 2600
    readonly property color shellFooterWave: "#29292D"
    // The explicit R2 typography trial uses the C++-registered Inter family.
    // Normal builds keep Windows Segoe UI with system sans fallback unchanged.
    readonly property string shellFontFamily:
        r2FontTrialFamily !== "" ? r2FontTrialFamily :
        (Qt.platform.os === "windows" ? "Segoe UI" : Qt.application.font.family)
    readonly property int sidebarExpandedWidth: 236
    readonly property int sidebarCompactWidth: 180
    readonly property int sidebarIntermediateWidth: 218
    readonly property int shellControlRadius: 6
    readonly property int shellPanelMotionMs: 210
    readonly property int shellWorkspaceMotionMs: 165
    readonly property color shellActionBorder: "#3E3E43"
    readonly property int sidebarCollapsedWidth: 76
    readonly property int pageHeadingSizeWide: 32
    readonly property int pageHeadingSizeCompact: 28
    readonly property int pageSubtitleSize: 15
    readonly property int sidebarActionHeight: 48
    readonly property int componentRadius: 10
    readonly property color primaryHover: "#303034"
    readonly property color warningSurface: "#FAF0DA"
    readonly property color warningInk: "#85510E"
    readonly property color danger: "#A52D3C"
    readonly property color dangerHover: "#8B2130"
    readonly property color dangerPressed: "#6D1824"
    readonly property color dangerSoft: "#F8E8EB"
    readonly property color neutralHover: "#EEEFF1"
    readonly property color disabledSurface: "#EBEBEE"
    readonly property color disabledInk: "#62626C"
    readonly property int focusWidth: 3
    readonly property int selectedWidth: 2
    readonly property int minimumTouchTarget: 44
}
