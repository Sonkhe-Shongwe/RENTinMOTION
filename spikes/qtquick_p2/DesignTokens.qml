import QtQuick

QtObject {
    // Overview paper, rules and navigation feedback.
    readonly property color overviewPaper: "#F5F4EF"
    readonly property color overviewInk: "#191A1B"
    readonly property color overviewMuted: "#5A5954"
    readonly property color overviewRule: "#D4D1C8"
    readonly property color overviewHover: "#EBE9E2"
    readonly property color overviewGraphite: "#1B1C1E"
    readonly property string overviewMono: Qt.platform.os === "windows" ? "Cascadia Mono" : "monospace"
    readonly property color navSelected: "#2C2D30"
    readonly property color navHover: "#222326"
    readonly property color navPressed: "#353638"
    readonly property color navFocus: "#EAE8DF"
    readonly property color navy: "#17324D"
    readonly property color teal: "#0F766E"
    readonly property color canvas: "#F7F5F0"
    // Grand Tour candidate: warm workbench and restrained navy editorial surfaces.
    readonly property color grandTourNavy: "#17283A"
    readonly property color grandTourPhotoMatte: "#F0EEE9"
    readonly property color surface: "#FFFFFF"
    readonly property color ice: "#EAF0F4"
    readonly property color mint: "#E8F5F0"
    readonly property color ink: "#5F6F82"
    readonly property color border: "#D8E2E8"
    readonly property color rented: "#1D4ED8"
    readonly property color sidebarSelected: "#D7F0E5"
    readonly property color quietSurface: "#F1F5F8"
    readonly property color pageHeading: "#111318"
    readonly property color secondaryText: "#535861"
    // Shared active input outline; 3.81:1 against the white field surface.
    readonly property color inputBorder: "#788492"
    // Cobalt workspace roles; legacy Fleet and Rentals remain until their slices.
    readonly property color cobaltInk: "#111318"
    readonly property color cobaltMuted: "#535861"
    readonly property color cobaltBorder: "#DCE0E5"
    readonly property color cobaltAccent: "#174DAB"
    readonly property color cobaltHover: "#103B86"
    readonly property color cobaltPressed: "#0D3273"
    readonly property color cobaltSelection: "#EDF3FF"
    readonly property color cobaltMatte: "#262D38"
    readonly property color cobaltSuccess: "#176348"
    readonly property color cobaltSuccessSoft: "#E4F2EB"
    readonly property color cobaltDanger: "#992B39"
    readonly property color cobaltWarning: "#79520B"
    readonly property color cobaltDisabled: "#E0E3E9"
    // Sidebar colours.
    readonly property color shell: "#101114"
    readonly property color shellText: "#EDF2FA"
    readonly property color shellMuted: "#C3CAD5"
    readonly property color shellBorder: "#343943"
    readonly property color shellHover: "#22252C"
    readonly property color shellSelected: "#25334A"
    readonly property color shellSelectedInk: "#EDF2FA"
    readonly property color shellSelectedBorder: "#43536C"
    readonly property color shellFocus: "#90B9FF"
    readonly property color shellAction: "#174DAB"
    // Cobalt D2: white command text on the approved darker blue hover.
    readonly property color shellActionHover: "#103B86"
    // M2 shared feedback: no geometric movement, no change to focus borders.
    readonly property color shellActionPressed: "#0D3273"
    readonly property color shellNavPressed: "#303846"
    readonly property color shellSelectedPressed: "#303F58"
    readonly property int hoverFeedbackMs: 120
    readonly property int pressFeedbackMs: 80
    readonly property color shellFooterWave: "#262D38"
    // The explicit R2 typography trial uses the C++-registered Inter family.
    // Normal builds keep Windows Segoe UI with system sans fallback unchanged.
    readonly property string shellFontFamily:
        r2FontTrialFamily !== "" ? r2FontTrialFamily :
        (Qt.platform.os === "windows" ? "Segoe UI" : Qt.application.font.family)
    readonly property int sidebarExpandedWidth: 236
    readonly property int sidebarCompactWidth: 180
    readonly property int sidebarIntermediateWidth: 218
    readonly property int shellControlRadius: 6
    readonly property int shellPanelMotionMs: 240
    readonly property int shellWorkspaceMotionMs: 200
    readonly property color shellActionBorder: "#426CB4"
    readonly property int sidebarCollapsedWidth: 76
    readonly property int pageHeadingSizeWide: 32
    readonly property int pageHeadingSizeCompact: 28
    readonly property int pageSubtitleSize: 15
    readonly property int sidebarActionHeight: 48
    readonly property int componentRadius: 10
    readonly property color primaryHover: "#0C625C"
    readonly property color warningSurface: "#FFF2D5"
    readonly property color warningInk: "#965A0A"
    readonly property color danger: "#B42318"
    readonly property color dangerHover: "#912018"
    readonly property color dangerPressed: "#771B16"
    readonly property color dangerSoft: "#FEECEB"
    readonly property color neutralHover: "#DCE8EF"
    readonly property color disabledSurface: "#E6EAEE"
    readonly property color disabledInk: "#6B7580"
    readonly property int focusWidth: 3
    readonly property int selectedWidth: 2
    readonly property int minimumTouchTarget: 44
}
