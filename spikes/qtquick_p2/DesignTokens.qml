import QtQuick

QtObject {
    // Shared paper, ink, rules and navigation feedback.
    readonly property color overviewPaper: "#F5F4EF"
    readonly property color overviewInk: "#191A1B"
    readonly property color overviewMuted: "#5A5954"
    readonly property color overviewRule: "#D4D1C8"
    readonly property color overviewHover: "#EBE9E2"
    readonly property color feedbackPressed: "#DFDDD3"
    readonly property color selectionSurface: "#E7EAE1"
    readonly property color selectionHover: "#DFE5D9"
    readonly property color selectionPressed: "#D2DCCB"
    readonly property color selectionEdge: "#9DAA96"
    readonly property color selectionInk: "#3A5140"
    readonly property color overviewGraphite: "#1B1C1E"
    readonly property string overviewMono: Qt.platform.os === "windows" ? "Cascadia Mono" : "monospace"
    readonly property color navSelected: "#2C2D30"
    readonly property color navHover: "#222326"
    readonly property color navPressed: "#353638"
    readonly property color navFocus: "#EAE8DF"
    readonly property color navy: "#2B2C2D"
    readonly property color teal: "#365F4D"
    readonly property color canvas: "#F5F4EF"
    // Graphite stages for reference media and review.
    readonly property color grandTourNavy: "#1B1C1E"
    readonly property color grandTourPhotoMatte: "#E5E2D9"
    readonly property color surface: "#FBFAF6"
    readonly property color ice: "#EAE8DF"
    readonly property color mint: "#E4EAE1"
    readonly property color ink: "#5A5954"
    readonly property color border: "#D7D3C8"
    readonly property color rented: "#41433F"
    readonly property color sidebarSelected: "#E1E7DE"
    readonly property color quietSurface: "#EEECE4"
    readonly property color pageHeading: "#191A1B"
    readonly property color secondaryText: "#5A5954"
    // Shared active input outline; 3.81:1 against the white field surface.
    readonly property color inputBorder: "#8B877B"
    // Roles shared by the existing native controls.
    readonly property color cobaltInk: "#191A1B"
    readonly property color cobaltMuted: "#5A5954"
    readonly property color cobaltBorder: "#D4D1C8"
    readonly property color cobaltAccent: "#242726"
    readonly property color cobaltHover: "#424541"
    readonly property color cobaltPressed: "#101211"
    readonly property color cobaltSelection: "#E3E4DC"
    readonly property color cobaltMatte: "#262825"
    readonly property color cobaltSuccess: "#315C49"
    readonly property color cobaltSuccessSoft: "#E3EBE3"
    readonly property color cobaltDanger: "#8A3030"
    readonly property color cobaltWarning: "#794513"
    readonly property color cobaltDisabled: "#E5E2DA"
    // Sidebar colours.
    readonly property color shell: "#101114"
    readonly property color shellText: "#EDF2FA"
    readonly property color shellMuted: "#CECDC5"
    readonly property color shellBorder: "#343530"
    readonly property color shellHover: "#272822"
    readonly property color shellSelected: "#33352F"
    readonly property color shellSelectedInk: "#F2F0E8"
    readonly property color shellSelectedBorder: "#57584D"
    readonly property color shellFocus: "#E7E6DC"
    readonly property color shellAction: "#343731"
    // Cobalt D2: white command text on the approved darker blue hover.
    readonly property color shellActionHover: "#484A3F"
    // M2 shared feedback: no geometric movement, no change to focus borders.
    readonly property color shellActionPressed: "#1F211D"
    readonly property color shellNavPressed: "#353638"
    readonly property color shellSelectedPressed: "#414238"
    readonly property int hoverFeedbackMs: 130
    readonly property int pressFeedbackMs: 75
    readonly property int scrollFeedbackMs: 160
    readonly property int inspectorArrivalMs: 190
    readonly property int scrollDeceleration: 2600
    readonly property color shellFooterWave: "#343530"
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
    readonly property color shellActionBorder: "#45463D"
    readonly property int sidebarCollapsedWidth: 76
    readonly property int pageHeadingSizeWide: 32
    readonly property int pageHeadingSizeCompact: 28
    readonly property int pageSubtitleSize: 15
    readonly property int sidebarActionHeight: 48
    readonly property int componentRadius: 10
    readonly property color primaryHover: "#0C625C"
    readonly property color warningSurface: "#F4E7D3"
    readonly property color warningInk: "#784419"
    readonly property color danger: "#B42318"
    readonly property color dangerHover: "#912018"
    readonly property color dangerPressed: "#771B16"
    readonly property color dangerSoft: "#FEECEB"
    readonly property color neutralHover: "#EBE9E2"
    readonly property color disabledSurface: "#E5E2DA"
    readonly property color disabledInk: "#6A685F"
    readonly property int focusWidth: 3
    readonly property int selectedWidth: 2
    readonly property int minimumTouchTarget: 44
}
