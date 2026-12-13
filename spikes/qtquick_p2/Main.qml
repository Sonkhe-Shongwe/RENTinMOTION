import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ApplicationWindow {
    id: window
    width: 1500; height: 860
    minimumWidth: 1024; minimumHeight: 660
    visible: true
    title: p7SqlLabEnabled ? "RENTinMOTION · SQLite Lab" : "RENTinMOTION"

    DesignTokens { id: designTokens }

    component StudioOperationButton: Button {
        id: command
        property bool primaryCommand: false
        DesignTokens { id: commandTokens }
        implicitHeight: 44
        // Measure the full unelided label independently of the content item's assigned width.
        readonly property real requiredCommandWidth: Math.max(108, Math.ceil(commandMetrics.advanceWidth) + 32)
        implicitWidth: requiredCommandWidth
        Layout.minimumWidth: requiredCommandWidth
        TextMetrics { id: commandMetrics; text: command.text; font: commandText.font }
        hoverEnabled: true
        activeFocusOnTab: true
        padding: 12
        background: Rectangle {
            radius: 6
            color: !command.enabled ? commandTokens.cobaltDisabled :
                   command.primaryCommand ?
                       (command.down ? commandTokens.cobaltPressed :
                        command.hovered ? commandTokens.cobaltHover : commandTokens.cobaltAccent) :
                       (command.down ? commandTokens.cobaltSelection :
                        command.hovered ? commandTokens.canvas : commandTokens.surface)
            border.color: command.activeFocus ? commandTokens.cobaltInk : commandTokens.cobaltBorder
            border.width: command.activeFocus ? commandTokens.focusWidth : 1
        }
        contentItem: Text {
            id: commandText
            text: command.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: !command.enabled ? commandTokens.disabledInk :
                   command.primaryCommand ? "#FFFFFF" : commandTokens.cobaltInk
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    component StudioPhotoButton: Button {
        id: photoCommand
        readonly property color commandSurface: photoCommand.down ? designTokens.shellSelectedPressed :
                    photoCommand.hovered ? designTokens.shellSelected : designTokens.shell
        implicitHeight: 30
        implicitWidth: Math.max(62, Math.ceil(photoCommandMetrics.advanceWidth) + 16)
        TextMetrics { id: photoCommandMetrics; text: photoCommand.text; font: photoCommandText.font }
        hoverEnabled: true
        activeFocusOnTab: true
        padding: 5
        background: Rectangle {
            radius: 5
            color: photoCommand.commandSurface
            border.color: photoCommand.activeFocus ? designTokens.shellFocus : designTokens.shellSelectedBorder
            border.width: photoCommand.activeFocus ? designTokens.focusWidth : 1
        }
        contentItem: Text {
            id: photoCommandText
            text: photoCommand.text
            color: photoCommand.enabled ? designTokens.shellText : designTokens.shellMuted
            font.pixelSize: 11
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    // Native ComboBox behavior and popup are retained; only the closed field
    // uses the same accessible surface as the other operations controls.
    component StudioOperationCombo: ComboBox {
        implicitHeight: 44
        Layout.minimumHeight: 44
        hoverEnabled: true
        background: Rectangle {
            radius: 6
            color: !parent.enabled ? designTokens.disabledSurface : designTokens.surface
            border.width: parent.activeFocus ? designTokens.focusWidth : 1
            border.color: parent.activeFocus ? designTokens.cobaltAccent : "#788492"
        }
    }

    component StudioOperationHeader: Rectangle {
        id: studioHeader
        property string heading: ""
        property string eyebrow: "RENTINMOTION  /  WORKSPACE TOOLS"
        implicitHeight: 70
        color: designTokens.grandTourNavy
        radius: 8
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 3
            Label {
                text: studioHeader.eyebrow
                color: "#A9C8FF"
                font.pixelSize: 10
                font.letterSpacing: 1.1
                font.weight: Font.DemiBold
            }
            Label {
                text: studioHeader.heading
                color: "#FFFFFF"
                font.pixelSize: 23
                font.weight: Font.DemiBold
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }
    // Keep the native Windows titlebar to preserve window accessibility.
    // MotionPolicy is C++-owned; no OS rules or filesystem access in QML.
    readonly property bool reducedMotion: motionPolicy.reducedMotion
    readonly property int selectionFadeMs: motionPolicy.selectionFadeMs
    readonly property color navy: designTokens.navy
    readonly property color teal: designTokens.teal
    readonly property color canvas: designTokens.canvas
    readonly property color ice: designTokens.ice
    readonly property color mint: designTokens.mint
    readonly property color ink: designTokens.ink
    property int workspace: 0
    property bool gallery: reportActions.fleetView !== "Table"
    // Shell presentation only: never changes workspace, selection or C++ records.
    property bool sidebarCollapsed: false
    // Animate one presentation-only progress value, never the workspace or
    // domain state. The P4 OS motion policy disables all decorative motion.
    readonly property int sidebarMotionMs: window.reducedMotion ? 0 : designTokens.shellPanelMotionMs
    property real sidebarCollapseProgress: window.sidebarCollapsed ? 1 : 0
    Behavior on sidebarCollapseProgress {
        enabled: !window.reducedMotion
        NumberAnimation {
            duration: window.sidebarMotionMs
            easing.type: Easing.OutCubic
        }
    }
    // M3-A: destination content comes into view gently, but the route, heading,
    // selected sidebar radio and C++ authority all change immediately.
    // No delayed input, modal transition or fabricated loading state.
    readonly property int workspaceArrivalMs: window.reducedMotion ? 0 : designTokens.shellWorkspaceMotionMs
    NumberAnimation {
        id: workspaceArrival
        target: workspacePages
        property: "opacity"
        from: 0.72
        to: 1.0
        duration: window.workspaceArrivalMs
        easing.type: Easing.OutCubic
    }
    onWorkspaceChanged: {
        if (window.reducedMotion) {
            workspaceArrival.stop()
            workspacePages.opacity = 1.0
        } else {
            workspaceArrival.restart()
        }
    }
    onReducedMotionChanged: {
        if (window.reducedMotion) {
            workspaceArrival.stop()
            workspacePages.opacity = 1.0
        }
    }
    // Booking opens only from the persistent primary sidebar action,
    // or from the Fleet preselected-vehicle command. Return to a real
    // visible, focusable sidebar control after any booking exit.
    // Confirmed receipt survives closing the ephemeral preview dialog.
    // Only the C++-verified success branch populates this display string.
    property string bookingReceiptNotice: ""
    // The latest reviewed return outcome takes precedence in the shared
    // status lane, without erasing the independently retained booking receipt.
    property string returnOutcomeNotice: ""
    property bool returnOutcomeSucceeded: false
    // Cancellation is a separate informational outcome, never a receipt.
    property string bookingCancelledNotice: ""
    property string rentalLookupFeedback: ""
    property string returnLookupFeedback: ""
    // The C++ read service owns all due-date decisions. The local calendar
    // key is only a cheap reason to ask it for a fresh read-only snapshot.
    // It prevents all-day stale Due today / Overdue labels across midnight
    // or after the desktop resumes from sleep.
    property string lastRentalCalendarDay: Qt.formatDate(new Date(), "yyyy-MM-dd")
    function refreshRentalDueIfCalendarChanged(dayKey) {
        if (!dayKey || dayKey === window.lastRentalCalendarDay)
            return false
        window.lastRentalCalendarDay = dayKey
        rentalsModel.refresh()
        return true
    }
    onActiveChanged: {
        if (active)
            window.refreshRentalDueIfCalendarChanged(
                Qt.formatDate(new Date(), "yyyy-MM-dd"))
    }
    Timer {
        objectName: "rentalDayRefreshTimer"
        interval: 60000
        running: window.visible
        repeat: true
        onTriggered: window.refreshRentalDueIfCalendarChanged(
            Qt.formatDate(new Date(), "yyyy-MM-dd"))
    }
    // Last replacement outcome is shown in the existing Fleet message lane.
    // Capture the target before the native picker can change focus/selection.
    property string photoChangeTargetId: ""
    property string photoChangeNotice: ""
    property string photoResetTargetId: ""
    // Locked, read-only reference-image inspection. Neither the preview
    // nor its close action changes authoritative fleet/photo storage.
    property string fullPhotoTargetId: ""
    property string fullPhotoTargetName: ""

    function openFullFleetPhoto() {
        if (window.workspace !== 1 || fleet.selectedId === "" ||
                !fleetPhotos.hasPhoto(fleet.selectedId) ||
                inspectorPhoto.status !== Image.Ready)
            return false
        window.fullPhotoTargetId = fleet.selectedId
        window.fullPhotoTargetName = fleet.selectedName
        fleetFullPhotoDialog.open()
        return true
    }

    // Open the booking dialog after the Rentals workspace has loaded.
    function beginNewRental(fromSidebar) {
        if (bookingDialog.visible || (primarySqliteWorkspace &&
                (!fleet.snapshotAvailable || !rentalsModel.snapshotAvailable))) return false
        window.bookingReceiptNotice = ""
        window.bookingCancelledNotice = ""
        window.returnOutcomeNotice = ""
        window.returnOutcomeSucceeded = false
        bookingActions.discardPreview()
        window.workspace = 2
        Qt.callLater(function() {
            if (window.workspace === 2 && !bookingDialog.visible)
                bookingDialog.open()
        })
        return true
    }

    // Carry the exact selected, AVAILABLE Fleet ID into the existing native
    // guided booking modal. C++ quote/confirm still owns all business rules.
    function bookSelectedFleetVehicle() {
        if (window.workspace !== 1 || fleet.selectedId === "" ||
                !fleet.selectedAvailable)
            return
        const selectedId = fleet.selectedId
        window.bookingReceiptNotice = ""
        window.bookingCancelledNotice = ""
        window.returnOutcomeNotice = ""
        window.returnOutcomeSucceeded = false
        bookingActions.discardPreview()
        window.workspace = 2
        Qt.callLater(function() {
            if (window.workspace !== 2 || fleet.selectedId !== selectedId ||
                    !fleet.selectedAvailable)
                return
            bookingVehicleId.text = selectedId
            bookingDialog.open()
        })
    }

    color: canvas
    // Keep the C++ photo store authoritative. This function is exercised in
    // real native QML tests, not merely by staging Add Vehicle media.
    function applySelectedFleetPhoto(fileUrl) {
        const id = window.photoChangeTargetId
        window.photoChangeTargetId = ""
        if((persistentFictionalDemo && !primarySqliteWorkspace) || window.workspace !== 1 || id === "" ||
                fleet.selectedId !== id) {
            window.photoChangeNotice = "Photo unchanged. Select the vehicle again before changing its photo."
            return false
        }
        const saved = fleetPhotos.replaceFor(id, fileUrl)
        window.photoChangeNotice = saved
            ? "Photo updated for " + id + " in this session."
            : "Photo unchanged for " + id + ". " + fleetPhotos.feedback
        return saved
    }

    // Explicit window ownership is necessary for a Qt Quick file dialog opened
    // from another popup: QObject ancestry alone need not resolve a window.
    FileDialog {
        id: reportCsvPicker
        objectName: "reportCsvPicker"
        parentWindow: window
        title: "Save reviewed fictional report to a new CSV"
        options: FileDialog.DontUseNativeDialog | FileDialog.DontConfirmOverwrite
        acceptLabel: "Save reviewed CSV"
        fileMode: FileDialog.SaveFile
        nameFilters: ["CSV files (*.csv)"]
        defaultSuffix: "csv"
        onAccepted: {
            reportActions.exportReviewed(selectedFile)
            Qt.callLater(function(){if(reportDialog.visible && reportExportButton.enabled)reportExportButton.forceActiveFocus(Qt.TabFocusReason)})
        }
        onRejected: Qt.callLater(function(){if(reportDialog.visible && reportExportButton.enabled)reportExportButton.forceActiveFocus(Qt.TabFocusReason)})
    }

    // Only explicitly chosen local media may override a fictional Fleet photo.
    // Cancel never mutates the prior photo or the rental business records.
    FileDialog {
        id: selectedFleetPhotoDialog
        objectName: "fleetReplacePhotoPicker"
        title: "Choose a replacement vehicle photo"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            window.applySelectedFleetPhoto(selectedFile)
            Qt.callLater(function() {
                if (window.workspace === 1 && fleetReplacePhotoButton.visible &&
                        fleetReplacePhotoButton.enabled)
                    fleetReplacePhotoButton.forceActiveFocus(Qt.TabFocusReason)
            })
        }
        onRejected: {
            window.photoChangeTargetId = ""
            Qt.callLater(function() {
                if (window.workspace === 1 && fleetReplacePhotoButton.visible &&
                        fleetReplacePhotoButton.enabled)
                    fleetReplacePhotoButton.forceActiveFocus(Qt.TabFocusReason)
            })
        }
    }

    // A reset removes only the optional local override after user
    // confirmation. Default repo imagery and C++ fleet records are untouched.
    function confirmFleetPhotoReset() {
        const id = window.photoResetTargetId
        window.photoResetTargetId = ""
        if ((persistentFictionalDemo && !primarySqliteWorkspace) || window.workspace !== 1 || id === "" ||
                fleet.selectedId !== id) {
            window.photoChangeNotice = "Photo unchanged. Select the vehicle again before restoring the default."
            return false
        }
        const restored = fleetPhotos.restoreDefaultFor(id)
        window.photoChangeNotice = restored
            ? "Default image restored for " + id + "."
            : "Photo unchanged for " + id + ". " + fleetPhotos.feedback
        return restored
    }

    Dialog {
        id: fleetRestorePhotoDialog
        objectName: "fleetRestorePhotoDialog"
        title: "Restore default image?"
        padding: 14
        background: Rectangle {
            color: designTokens.surface
            radius: 10
            border.color: designTokens.cobaltBorder
        }
        header: StudioOperationHeader {
            heading: fleetRestorePhotoDialog.title
            eyebrow: "RENTINMOTION  /  VEHICLE IMAGERY"
        }
        modal: true
        focus: true
        width: Math.min(420, parent ? parent.width - 48 : 400)
        x: parent ? (parent.width - width) / 2 : 0
        y: parent ? (parent.height - height) / 2 : 0
        standardButtons: Dialog.NoButton
        closePolicy: Popup.CloseOnEscape
        onAccepted: window.confirmFleetPhotoReset()
        onClosed: {
            window.photoResetTargetId = ""
            // After removal the reset action hides. Restore focus to an
            // available, visible Inspector control rather than losing it.
            Qt.callLater(function() {
                if (window.workspace !== 1)
                    return
                if (fleetRestoreDefaultPhotoButton.visible &&
                        fleetRestoreDefaultPhotoButton.enabled)
                    fleetRestoreDefaultPhotoButton.forceActiveFocus(Qt.TabFocusReason)
                else if (fleetReplacePhotoButton.visible &&
                         fleetReplacePhotoButton.enabled)
                    fleetReplacePhotoButton.forceActiveFocus(Qt.TabFocusReason)
            })
        }
        contentItem: ColumnLayout {
            spacing: 14
            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Remove the custom photo for " + window.photoResetTargetId
                      + "? The original illustration or neutral vehicle silhouette will return. "
                      + "This cannot recover the custom photo."
                color: window.navy
                Accessible.name: text
            }
            RowLayout {
                Layout.fillWidth: true
                StudioOperationButton {
                    objectName: "fleetRestoreDefaultCancel"
                    text: "Keep photo"
                    activeFocusOnTab: true
                    onClicked: fleetRestorePhotoDialog.reject()
                }
                Item { Layout.fillWidth: true }
                StudioOperationButton {
                    objectName: "fleetRestoreDefaultConfirm"
                    primaryCommand: true
                    text: "Restore default"
                    activeFocusOnTab: true
                    Accessible.name: "Confirm removing the custom vehicle photo"
                    onClicked: fleetRestorePhotoDialog.accept()
                }
            }
        }
    }

    // Show the FULL reference image without Gallery/Inspector cropping.
    // This is a reversible inspection aid, not a newly licensed photo.
    Dialog {
        id: fleetFullPhotoDialog
        objectName: "fleetFullPhotoDialog"
        title: "Full reference image"
        padding: 14
        background: Rectangle {
            color: designTokens.surface
            radius: 10
            border.color: designTokens.cobaltBorder
        }
        header: StudioOperationHeader {
            heading: fleetFullPhotoDialog.title
            eyebrow: "RENTINMOTION  /  VEHICLE IMAGERY"
        }
        modal: true
        focus: true
        standardButtons: Dialog.NoButton
        closePolicy: Popup.CloseOnEscape
        width: Math.min(860, parent ? parent.width - 40 : 820)
        height: Math.min(660, parent ? parent.height - 40 : 600)
        x: parent ? (parent.width - width) / 2 : 0
        y: parent ? (parent.height - height) / 2 : 0
        readonly property var activeCredit: fleetPhotos.revision >= 0 &&
            window.fullPhotoTargetId !== ""
            ? fleetPhotos.attributionFor(window.fullPhotoTargetId) : ({})
        onClosed: {
            window.fullPhotoTargetId = ""
            window.fullPhotoTargetName = ""
            Qt.callLater(function() {
                if (window.workspace === 1 && fleetViewFullPhotoButton.visible &&
                        fleetViewFullPhotoButton.enabled)
                    fleetViewFullPhotoButton.forceActiveFocus(Qt.TabFocusReason)
            })
        }
        contentItem: ColumnLayout {
            spacing: 10
            Label {
                objectName: "fleetFullPhotoHeading"
                Layout.fillWidth: true
                text: window.fullPhotoTargetName + " · " + window.fullPhotoTargetId
                color: window.navy
                font.bold: true
                font.pixelSize: 18
                elide: Text.ElideRight
                Accessible.name: text
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: designTokens.cobaltMatte
                radius: 10
                clip: true
                Image {
                    id: fleetFullPhotoImage
                    objectName: "fleetFullPhotoImage"
                    anchors.fill: parent
                    anchors.margins: 8
                    source: window.fullPhotoTargetId !== "" &&
                            fleetPhotos.hasPhoto(window.fullPhotoTargetId)
                        ? "image://fleetphotos/" + window.fullPhotoTargetId +
                          "?v=" + fleetPhotos.revision : ""
                    fillMode: Image.PreserveAspectFit
                    cache: false
                    asynchronous: false
                    Accessible.name: "Full uncropped illustrative reference photo for " +
                                     window.fullPhotoTargetName
                    Accessible.description: "Complete source image fitted within the viewing area, " +
                                            "not a photograph of the actual rented vehicle"
                }
            }
            Label {
                objectName: "fleetFullPhotoDisclosure"
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Illustrative model reference only. This is not a verified photo of an actual fleet vehicle."
                color: window.ink
                font.pixelSize: 12
                Accessible.name: text
            }
            Label {
                objectName: "fleetFullPhotoCredit"
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: fleetFullPhotoDialog.activeCredit.kind === "custom"
                    ? "Operator-selected photo · licence not verified"
                    : fleetFullPhotoDialog.activeCredit.creator
                      ? "Photo: " + fleetFullPhotoDialog.activeCredit.creator +
                        " · " + fleetFullPhotoDialog.activeCredit.licence
                      : "Photo source metadata unavailable; do not assume a licence."
                color: window.navy
                font.pixelSize: 12
                Accessible.name: text
            }
            Label {
                objectName: "fleetFullPhotoSource"
                Layout.fillWidth: true
                visible: !!fleetFullPhotoDialog.activeCredit.sourcePage
                text: "Original source: " + (fleetFullPhotoDialog.activeCredit.sourcePage || "")
                color: window.ink
                font.pixelSize: 11
                elide: Text.ElideMiddle
                Accessible.name: text
                Accessible.description: "Offline source reference; no network request is made"
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                StudioOperationButton {
                    objectName: "fleetFullPhotoClose"
                    text: "Close"
                    activeFocusOnTab: true
                    Accessible.name: "Close full image and return to vehicle details"
                    onClicked: fleetFullPhotoDialog.close()
                }
            }
        }
    }

    // Arrow keys are for moving between *vehicles* only while Fleet has
    // keyboard focus. The view scrolls only to reveal a newly focused vehicle.
    // Search text and ComboBox controls retain their native arrow behaviour.
    function navigateVehicles(deltaRow, deltaColumn) {
        const view = window.gallery ? galleryView : tableView
        if (view.count === 0)
            return
        const columns = window.gallery
                      ? Math.max(1, Math.round(galleryView.width / galleryView.cellWidth))
                      : 1
        const selected = fleet.selectedVisibleIndex()
        // When a previous selection is filtered out, restart on the first
        // visible vehicle instead of navigating from a stale source row.
        let current = selected >= 0 && selected < view.count ? selected : -1
        let target = current < 0 ? 0 : current
        if (current >= 0) {
            if (deltaRow !== 0)
                target = Math.max(0, Math.min(view.count - 1, current + deltaRow * columns))
            else if (deltaColumn !== 0) {
                const col = current % columns
                if (deltaColumn > 0 && col + 1 < columns && current + 1 < view.count)
                    target = current + 1
                else if (deltaColumn < 0 && col > 0)
                    target = current - 1
            }
        }
        // At a collection boundary the arrow is consumed, but neither the
        // selected ID nor the scroll position should move.
        if (target === current && current >= 0)
            return
        view.currentIndex = target
        fleet.selectVisibleIndex(target)
        if (window.gallery)
            galleryView.positionViewAtIndex(target, GridView.Contain)
        else
            tableView.positionViewAtIndex(target, ListView.Contain)
    }

    // A proxy reorder can change the visible row without changing the stable
    // vehicle ID. Keep BOTH views' current rows aligned with the C++ selection.
    // Defer until Qt has applied any pending model layout/filter changes.
    function syncCurrentVehicle() {
        const row = fleet.selectedVisibleIndex()
        galleryView.currentIndex = row
        tableView.currentIndex = row
    }

    Connections {
        target: fleet
        function onSelectionChanged() {
            Qt.callLater(window.syncCurrentVehicle)
            window.photoChangeNotice = ""
            // A read-only preview must never show a prior vehicle after
            // the authoritative C++ selection has changed.
            if (window.fullPhotoTargetId !== "" &&
                    fleet.selectedId !== window.fullPhotoTargetId)
                fleetFullPhotoDialog.close()
        }
        function onQueryChanged() { Qt.callLater(window.syncCurrentVehicle) }
        function onStatusChanged() { Qt.callLater(window.syncCurrentVehicle) }
        function onSortByChanged() { Qt.callLater(window.syncCurrentVehicle) }
    }

    // Translate only C++ due-state codes for operator display. Dates,
    // overdue decisions, contract status and writes remain C++-owned.
    function dueStateLabel(state) {
        switch (state) {
        case "NotApplicable": return "No return due"
        case "NotDue": return "On schedule"
        case "DueToday": return "Due today"
        case "Overdue": return "Overdue"
        default: return "Due date unavailable"
        }
    }

    // Presentation formatting only; the C++ value is authoritative.
    function exactMoney(text) {
        if (text === "Unavailable" || text === "") return "Unavailable"
        const parts = text.split(".")
        return "R " + parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",") + "." + parts[1]
    }
    function rentalMoney(value) {
        const parts = Number(value || 0).toFixed(2).split(".")
        return "R " + parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",") +
               "." + parts[1]
    }

    // Rental Arrow navigation follows only C++-filtered visible rows. Text
    // input, filter buttons, Tab and Escape retain native key behaviour.
    function navigateRentals(delta) {
        if (rentalsModel.count === 0)
            return
        const current = rentalsModel.selectedRow
        const target = current < 0 ? 0 :
                       Math.max(0, Math.min(rentalsModel.count - 1, current + delta))
        if (current === target)
            return
        if (rentalsModel.selectVisibleRow(target))
            rentalList.positionViewAtIndex(target, ListView.Contain)
    }

    function handleRentalArrow(event) {
        if (event.modifiers !== Qt.NoModifier)
            return
        if (event.key === Qt.Key_Up) {
            if (rentalsModel.selectedRow <= 0)
                focusEnabled(rentalLookupField)
            else
                navigateRentals(-1)
        } else if (event.key === Qt.Key_Down) {
            if (rentalsModel.count > 0 &&
                    rentalsModel.selectedRow === rentalsModel.count - 1) {
                if (!focusEnabled(showContractDetailsButton))
                    navigateRentals(1)
            } else
                navigateRentals(1)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter ||
                   event.key === Qt.Key_Space)
            openSelectedRentalDetails(true)
        else
            return
        event.accepted = true
    }

    // UX-CTRL-003: remembering region focus is distinct from selected C++ IDs.
    property int lastOverviewQuickFocus: 0
    property int lastRentalStatusFocus: 0
    property int lastRentalDueFocus: 0
    property int lastRentalReturnFocus: 0
    property int lastRentalActionFocus: 0
    // A vertical transition must reveal its destination inside Rentals.
    // No global pixel-distance navigation search is performed.
    function revealRentalFocus(item) {
        if (window.workspace !== 2 || !rentalsPageScroll.visible) return
        const top = item.mapToItem(rentalPageContent,0,0).y
        const bottom = top + item.height
        const page = rentalsPageScroll
        const maxY = Math.max(0,page.contentHeight-page.height)
        let next = page.contentY
        if (top < next + 12 || item.height > page.height - 24)
            next = top - 12
        else if (bottom > next + page.height - 12)
            next = bottom - page.height + 12
        page.contentY = Math.max(0,Math.min(maxY,next))
    }
    // Only explicit bounded neighbors are navigated. Text native caret wins.
    function focusEnabled(item) {
        if (!item || !item.visible || !item.enabled)
            return false
        item.forceActiveFocus(Qt.TabFocusReason)
        revealRentalFocus(item)
        return true
    }
    function focusRentalStatus() {
        return focusEnabled(rentalStatusRepeater.itemAt(lastRentalStatusFocus)) ||
               focusEnabled(rentalStatusRepeater.itemAt(0))
    }
    function focusRentalDue() {
        return focusEnabled(rentalDueRepeater.itemAt(lastRentalDueFocus)) ||
               focusEnabled(rentalDueRepeater.itemAt(0))
    }
    function focusReturnLookup() {
        const previous = lastRentalReturnFocus === 1
            ? returnLookupButton : returnLookupField
        return focusEnabled(previous) || focusEnabled(returnLookupField)
    }
    function focusRentalAction() {
        // After removing the duplicate register create action, the global
        // primary command remains the safe fallback for unselected records.
        const controls = [appSidebar.primaryAction,returnSelectedButton,
                          archiveActionButton,deleteArchivedButton]
        return focusEnabled(controls[lastRentalActionFocus]) ||
               focusEnabled(appSidebar.primaryAction)
    }
    function rentalActionKey(event,index) {
        if (event.modifiers !== Qt.NoModifier) return
        const controls = [appSidebar.primaryAction,returnSelectedButton,
                          archiveActionButton,deleteArchivedButton]
        if (activateFocusedButton(event,controls[index])) return
        if (event.key === Qt.Key_Left) {
            if (index === 0) focusSidebar()
            else {
                for(let i=index-1;i>=1;--i)
                    if(focusEnabled(controls[i]))break
            }
        } else if (event.key === Qt.Key_Right) {
            for(let i=Math.max(1,index+1);i<controls.length;++i)
                if(focusEnabled(controls[i]))break
        } else if (event.key === Qt.Key_Up) {
            if(index!==0)focusEnabled(appSidebar.primaryAction)
        } else if (event.key === Qt.Key_Down) {
            if(index===0) {
                let next = false
                if(lastRentalActionFocus>0)
                    next=focusEnabled(controls[lastRentalActionFocus])
                if(!next)for(let i=1;i<controls.length;++i)
                    if(focusEnabled(controls[i])){next=true;break}
                if(!next)focusReturnLookup()
            } else focusReturnLookup()
        } else return
        event.accepted = true
    }
    function overviewRecentKey(event,index) {
        if (event.modifiers !== Qt.NoModifier) return
        if (activateFocusedButton(event,overviewRecentRepeater.itemAt(index)))
            return
        if (event.key === Qt.Key_Up) {
            if (index===0)
                focusEnabled([overviewActiveButton,overviewFleetButton,
                              overviewOverdueAction][lastOverviewQuickFocus])
            else
                focusEnabled(overviewRecentRepeater.itemAt(index-1))
        } else if (event.key === Qt.Key_Down)
            focusEnabled(overviewRecentRepeater.itemAt(index+1))
        else if (event.key === Qt.Key_Left)
            focusSidebar()
        else return
        event.accepted = true
    }
    function focusSidebar() {
        return focusEnabled(appSidebar.navigationItems.itemAt(window.workspace))
    }
    function enterWorkspaceContent(index) {
        if (index !== window.workspace)
            return false
        if (index === 0)
            return focusEnabled(overviewActiveButton)
        if (index === 1)
            return focusEnabled(search)
        if (index === 2)
            return focusEnabled(rentalStatusRepeater.itemAt(0))
        return false // Lab is a separate opt-in surface with its own focus.
    }
    function activateFocusedButton(event, button) {
        if (event.modifiers !== Qt.NoModifier ||
            (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) ||
            !button || !button.visible || !button.enabled)
            return false
        button.clicked()
        event.accepted = true
        return true
    }
    function overviewQuickKey(event, index) {
        if (event.modifiers !== Qt.NoModifier)
            return
        const controls = [overviewActiveButton, overviewFleetButton,
                          overviewOverdueAction]
        if (activateFocusedButton(event,controls[index]))
            return
        if (event.key === Qt.Key_Down) {
            if (focusEnabled(overviewRecentRepeater.itemAt(0)))
                event.accepted = true
            return
        }
        if (event.key === Qt.Key_Left) {
            if (index === 0)
                focusSidebar()
            else {
                for (let i=index-1; i>=0; --i)
                    if (focusEnabled(controls[i])) break
            }
        } else if (event.key === Qt.Key_Right) {
            for (let i=index+1; i<controls.length; ++i)
                if (focusEnabled(controls[i])) break
        } else return
        event.accepted = true
    }
    function rentalStatusKey(event, index) {
        if (event.modifiers !== Qt.NoModifier)
            return
        if (activateFocusedButton(event,rentalStatusRepeater.itemAt(index)))
            return
        if (event.key === Qt.Key_Left) {
            if (index === 0) focusSidebar()
            else focusEnabled(rentalStatusRepeater.itemAt(index-1))
        } else if (event.key === Qt.Key_Right)
            focusEnabled(rentalStatusRepeater.itemAt(index+1))
        else if (event.key === Qt.Key_Up)
            focusReturnLookup()
        else if (event.key === Qt.Key_Down)
            focusRentalDue()
        else return
        event.accepted = true
    }
    function rentalDueKey(event, index) {
        if (event.modifiers !== Qt.NoModifier)
            return
        if (activateFocusedButton(event,rentalDueRepeater.itemAt(index)))
            return
        if (event.key === Qt.Key_Left) {
            if (index === 0) focusSidebar()
            else focusEnabled(rentalDueRepeater.itemAt(index-1))
        } else if (event.key === Qt.Key_Right)
            focusEnabled(rentalDueRepeater.itemAt(index+1))
        else if (event.key === Qt.Key_Up)
            focusRentalStatus()
        else if (event.key === Qt.Key_Down)
            focusEnabled(rentalLookupField)
        else return
        event.accepted = true
    }
    function focusFleetCollection() {
        const view = window.gallery ? galleryView : tableView
        if (!view || !view.visible)
            return false
        if (view.count > 0) {
            const selected = fleet.selectedVisibleIndex()
            view.currentIndex = selected >= 0 ? selected : 0
            view.positionViewAtIndex(view.currentIndex, GridView.Contain)
        }
        return focusEnabled(view)
    }
    function fleetViewToggleKey(event, useGallery) {
        if (event.modifiers !== Qt.NoModifier)
            return
        if (activateFocusedButton(event,
                useGallery ? fleetGalleryToggle : fleetTableToggle))
            return
        if (event.key === Qt.Key_Down) {
            if (focusFleetCollection())
                event.accepted = true
        } else if (event.key === Qt.Key_Up) {
            if (focusEnabled(search))
                event.accepted = true
        } else if (event.key === Qt.Key_Right && useGallery) {
            if (focusEnabled(fleetTableToggle))
                event.accepted = true
        } else if (event.key === Qt.Key_Left && !useGallery) {
            if (focusEnabled(fleetGalleryToggle))
                event.accepted = true
        }
    }
    function enterRentalRecords() {
        if (!rentalsModel.snapshotAvailable)
            return false
        if (rentalsModel.count === 0)
            return focusEnabled(rentalEmptyReset)
        let row = rentalsModel.selectedRow
        if (row < 0) {
            if (!rentalsModel.selectVisibleRow(0))
                return false
            row = 0
        }
        rentalList.currentIndex = row
        rentalList.positionViewAtIndex(row, ListView.Contain)
        return focusEnabled(rentalList)
    }
    property bool contractDetailsFromRow: false
    property string contractDetailsOpenedId: ""
    function openSelectedRentalDetails(fromRow) {
        if (!rentalsModel.snapshotAvailable ||
                !rentalsModel.selectedContract.rentalId)
            return false
        window.contractDetailsOpenedId = rentalsModel.selectedRentalId
        window.contractDetailsFromRow = fromRow
        contractDetailsDialog.open()
        return true
    }
    function revokeOpenContractDetails() {
        if (contractDetailsDialog.visible)
            contractDetailsDialog.close()
    }

    // A deliberate lookup can reveal an ID hidden by the current filter.
    // Domain history and financial data are never modified by this route.
    function findRentalById() {
        const result = rentalsModel.locateForOperator(rentalLookupField.text)
        if (result !== "Selected") {
            window.rentalLookupFeedback = result === "Empty"
                ? "Enter a rental ID or vehicle ID."
                : result === "Ambiguous"
                  ? "Multiple rentals use that vehicle ID. Enter the exact rental ID."
                  : result === "Unavailable"
                    ? "Rental data unavailable. Lookup requires a verified refresh."
                    : "Rental or vehicle ID not found."
            return
        }
        window.rentalLookupFeedback = "Selected " + rentalsModel.selectedRentalId
        Qt.callLater(function() {
            if (window.workspace === 2 && rentalsModel.selectedRow >= 0) {
                rentalList.currentIndex = rentalsModel.selectedRow
                rentalList.positionViewAtIndex(rentalsModel.selectedRow, ListView.Contain)
                rentalList.forceActiveFocus(Qt.TabFocusReason)
            }
        })
    }

    // Legacy operator parity without auto-return: an ID resolves to one
    // ACTIVE record only, then the existing separate confirmation is required.
    function findActiveReturn() {
        const id = returnLookupField.text.trim()
        if (!rentalsModel.locateActiveReturn(id)) {
            window.returnLookupFeedback = id === ""
                ? "Enter an active rental or vehicle ID."
                : "No active rental matches that ID."
            return
        }
        window.returnLookupFeedback =
            "Ready to review return for " + rentalsModel.selectedRentalId
        Qt.callLater(function() {
            if (window.workspace === 2 && rentalsModel.selectedRow >= 0) {
                rentalList.currentIndex = rentalsModel.selectedRow
                rentalList.positionViewAtIndex(rentalsModel.selectedRow, ListView.Contain)
                if (returnSelectedButton.enabled)
                    returnSelectedButton.forceActiveFocus(Qt.TabFocusReason)
            }
        })
    }

    function syncCurrentRental() {
        rentalList.currentIndex = rentalsModel.selectedRow
    }

    // An existing modal review is no longer current after C++ replaces its
    // authoritative rental snapshot, even if the selected ID survives.
    // Capture only the FIRST invalidation reason for an open review.
    function invalidateOpenRentalReviews(reason) {
        if (returnConfirmation.visible && !returnConfirmation.reviewInvalidated) {
            returnConfirmation.reviewInvalidated = true
            returnConfirmation.reviewInvalidationReason = reason
        }
        if (archiveConfirmation.visible && !archiveConfirmation.reviewInvalidated) {
            archiveConfirmation.reviewInvalidated = true
            archiveConfirmation.reviewInvalidationReason = reason
        }
    }

    Connections {
        target: rentalsModel
        function onSelectionChanged() {
            if (contractDetailsDialog.visible &&
                    rentalsModel.selectedRentalId !== window.contractDetailsOpenedId)
                window.revokeOpenContractDetails()
            // Lookup feedback describes the result of a specific deliberate
            // selection. Pointer, keyboard, or domain navigation elsewhere
            // must not keep claiming an older record is selected.
            window.rentalLookupFeedback = ""
            window.returnLookupFeedback = ""
            // A temporary selection switch cannot revive previous consent,
            // even when it returns to the original rental ID.
            if (returnConfirmation.visible &&
                    rentalsModel.selectedRentalId !== returnConfirmation.targetId &&
                    !returnConfirmation.reviewInvalidated) {
                returnConfirmation.reviewInvalidated = true
                returnConfirmation.reviewInvalidationReason = "Selection changed."
            }
            if (archiveConfirmation.visible &&
                    rentalsModel.selectedRentalId !== archiveConfirmation.targetId &&
                    !archiveConfirmation.reviewInvalidated) {
                archiveConfirmation.reviewInvalidated = true
                archiveConfirmation.reviewInvalidationReason = "Selection changed."
            }
            Qt.callLater(window.syncCurrentRental)
        }
        // A clock rollover or any authoritative model refresh can alter the
        // visible contract details without emitting selectionChanged.
        function onModelReset() {
            // Never leave the old read-only modal showing stale money or status.
            window.revokeOpenContractDetails()
            // A reset may preserve selected ID while changing its state.
            // Neither lookup's earlier success/miss is current afterward.
            window.rentalLookupFeedback = ""
            window.returnLookupFeedback = ""
            window.invalidateOpenRentalReviews("Rental data refreshed.")
            Qt.callLater(window.syncCurrentRental)
        }
        function onStatusFilterChanged() {
            // A filter change can retain the selected ID without emitting
            // selectionChanged. Clear old lookup feedback in that case too.
            window.rentalLookupFeedback = ""
            window.returnLookupFeedback = ""
            Qt.callLater(window.syncCurrentRental)
        }
        function onSnapshotAvailabilityChanged() {
            if (!rentalsModel.snapshotAvailable)
                window.revokeOpenContractDetails()
            // A failed read leaves a last-known selection buffered but no
            // verified record. Never retain a misleading "Selected" receipt.
            window.rentalLookupFeedback = ""
            window.returnLookupFeedback = ""
            if (!rentalsModel.snapshotAvailable)
                window.invalidateOpenRentalReviews("Rental data unavailable.")
        }
    }

    function handleVehicleArrow(event) {
        // Deliberately do NOT intercept Tab/Shift+Tab, Enter/Space, Escape,
        // text-input cursor keys or native ComboBox arrow controls.
        if (event.modifiers !== Qt.NoModifier)
            return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter ||
                 event.key === Qt.Key_Space) {
            const view = window.gallery ? galleryView : tableView
            if (view.count > 0 && view.currentItem && view.currentItem.vehicleId)
                fleet.selectById(view.currentItem.vehicleId)
            else if (view.count > 0)
                navigateVehicles(0,0)
            event.accepted = true
            return
        }
        if (event.key === Qt.Key_Up) {
            const view = window.gallery ? galleryView : tableView
            const selected = fleet.selectedVisibleIndex()
            const row = selected >= 0 ? selected : Math.max(0,view.currentIndex)
            const columns = window.gallery
                ? Math.max(1,Math.round(galleryView.width/galleryView.cellWidth)) : 1
            if(row < columns)
                focusEnabled(window.gallery ? fleetGalleryToggle : fleetTableToggle)
            else
                navigateVehicles(-1,0)
        } else if (event.key === Qt.Key_Down) navigateVehicles(1,0)
        else if (window.gallery && event.key === Qt.Key_Left) navigateVehicles(0, -1)
        else if (window.gallery && event.key === Qt.Key_Right) navigateVehicles(0, 1)
        else return
        event.accepted = true
    }

    // Escape dismisses only a selection in the currently visible workspace.
    // Never mutate hidden Fleet state while reading Overview, nor capture
    // Escape when there is no active selection to dismiss.
    readonly property bool canDismissSelection:
        (window.workspace === 1 && fleet.selectedId !== "") ||
        (window.workspace === 2 && rentalsModel.selectedRentalId !== "")
    // Windows-standard search route: useful from Overview and Rentals without
    // requiring pointer navigation. Never steal keyboard input from a modal.
    Shortcut {
        sequence: "Ctrl+F"
        enabled: !bookingDialog.visible && !reservationDialog.visible && !operationsDialog.visible && !reportDialog.visible &&
                 !returnConfirmation.visible && !archiveConfirmation.visible &&
                 !archivedDeleteDialog.visible && !contractDetailsDialog.visible &&
                 !fleetAddDialog.visible && !fleetRemoveDialog.visible && !fleetEditDialog.visible
        onActivated: {
            window.workspace = 1
            Qt.callLater(function() {
                if (window.workspace === 1 && search.visible)
                    search.forceActiveFocus(Qt.ShortcutFocusReason)
            })
        }
    }
    Shortcut {
        sequence: "Escape"
        // The topmost modal owns Escape; selection clearing happens afterward.
        enabled: window.canDismissSelection &&
                 !bookingDialog.visible && !reservationDialog.visible && !operationsDialog.visible && !reportDialog.visible &&
                 !returnConfirmation.visible && !archiveConfirmation.visible &&
                 !archivedDeleteDialog.visible &&
                 !fleetAddDialog.visible && !fleetRemoveDialog.visible && !fleetEditDialog.visible
        onActivated: {
            if (window.workspace === 1) fleet.clearSelection()
            else if (window.workspace === 2) rentalsModel.clearSelection()
        }
    }

    // Page keys scroll the active operations page without changing rental
    // selection or business state. The SQLite Lab is opt-in and fictional only.
    function scrollOperationsPage(direction) {
        const page = window.workspace === 2 ? rentalsPageScroll :
                     (p7SqlLabEnabled && window.workspace === 3
                      ? p7SqlLabLoader.item : null)
        if (!page)
            return
        const limit = Math.max(0, page.contentHeight - page.height)
        const distance = Math.max(140, page.height * 0.8)
        page.contentY = Math.max(0, Math.min(limit, page.contentY + direction * distance))
    }
    Shortcut {
        sequence: "PgDown"
        enabled: (window.workspace === 2 ||
                  (p7SqlLabEnabled && window.workspace === 3)) &&
                 !bookingDialog.visible && !reservationDialog.visible && !operationsDialog.visible && !reportDialog.visible && !returnConfirmation.visible &&
                 !archiveConfirmation.visible && !archivedDeleteDialog.visible &&
                 !contractDetailsDialog.visible
        onActivated: window.scrollOperationsPage(1)
    }
    Shortcut {
        sequence: "PgUp"
        enabled: (window.workspace === 2 ||
                  (p7SqlLabEnabled && window.workspace === 3)) &&
                 !bookingDialog.visible && !reservationDialog.visible && !operationsDialog.visible && !reportDialog.visible && !returnConfirmation.visible &&
                 !archiveConfirmation.visible && !archivedDeleteDialog.visible &&
                 !contractDetailsDialog.visible
        onActivated: window.scrollOperationsPage(-1)
    }
    GridLayout {
        anchors.fill: parent
        columns: window.width >= 1430 && window.height >= 800 ? 1 : 2
        rowSpacing: 0
        columnSpacing: 0

        WorkspaceSidebar {
            id: appSidebar
            tokens: designTokens
            shellCollapsed: window.sidebarCollapsed
            shellProgress: window.sidebarCollapseProgress
            activeWorkspace: window.workspace
            viewportWidth: window.width
            viewportHeight: window.height
            sqlLab: p7SqlLabEnabled
            showcaseMode: portfolioShowcase
            primarySqliteMode: primarySqliteWorkspace
            persistentMode: persistentFictionalDemo
            vehicleCount: fleet.totalCount
            returnLookupFocus: function() { return window.focusReturnLookup() }
            onToggleRequested: window.sidebarCollapsed = !window.sidebarCollapsed
            onNewRentalRequested: window.beginNewRental(true)
            onWorkspaceRequested: (index) => { window.workspace = index }
            onEnterContentRequested: (index) => { window.enterWorkspaceContent(index) }
        }

        ColumnLayout {
            Layout.fillHeight: true
            Layout.fillWidth: true
            // Reclaim heading whitespace for the wide horizontal shell.
            Layout.margins: appSidebar.horizontalNavigation || window.height < 800 ? 14 : 20
            spacing: appSidebar.horizontalNavigation ? 8 : window.height < 800 ? 9 : 12

            WorkspaceHeader {
                // LDW review marker follows the native opt-in window title; normal QA unchanged.
                livePreview: window.title.endsWith(" | LIVE fictional preview")
                tokens: designTokens
                activeWorkspace: window.workspace
                viewportHeight: window.height
                sqlLab: p7SqlLabEnabled
                showcaseMode: portfolioShowcase
                primarySqliteMode: primarySqliteWorkspace
                persistentMode: persistentFictionalDemo
                vehicleCount: fleet.totalCount
                inkColor: window.ink
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: designTokens.border }
            RowLayout {
                objectName: "primaryReadUnavailableNotice"
                visible: primarySqliteWorkspace &&
                         (!fleet.snapshotAvailable || !rentalsModel.snapshotAvailable)
                Layout.fillWidth: true
                Label {
                    text: "Workspace records unavailable. Saved records are retained. Retry the read."
                    color: designTokens.cobaltWarning
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    Accessible.name: text
                }
                Button {
                    objectName: "primaryReadRetryButton"
                    text: "Retry read"
                    activeFocusOnTab: true
                    onClicked: {
                        bookingActions.discardPreview()
                        fleet.retrySnapshot()
                        rentalsModel.refresh()
                    }
                }
            }

            StackLayout {
                id: workspacePages
                objectName: "workspacePageStack"
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: window.workspace
                opacity: 1.0

                Flickable {
                    id: overviewScroll
                    objectName: "overviewScroll"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    readonly property bool narrowOverview: width < 900
                    contentWidth: width
                    contentHeight: overviewContent.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    ColumnLayout {
                        id: overviewContent
                        width: overviewScroll.width
                        // Top navigation consumes vertical space; reclaim it in
                        // the page rhythm without shrinking action hit targets.
                        spacing: appSidebar.horizontalNavigation ? 8 : window.height < 800 ? 10 : 12
                    GridLayout {
                        objectName: "overviewHeroGrid"
                        Layout.fillWidth: true
                        columns: 1
                        columnSpacing: 12
                        rowSpacing: 12
                    Rectangle {
                        id: editorialOverviewHero
                        objectName: "editorialOverviewHero"
                        property var overduePreview: rentalsModel.oldestOverduePreview
                        readonly property bool needsAttention:
                            rentalsModel.snapshotAvailable &&
                            rentalsModel.oldestOverdueRentalId !== ""
                        // Reference imagery follows verified C++ selection, never a mockup ID.
                        readonly property string featuredVehicleId: needsAttention
                            ? (overduePreview && overduePreview.vehicleId
                               ? overduePreview.vehicleId : "")
                            : (fleet.availableHighlights.length > 0
                               ? fleet.availableHighlights[0].vehicleId : "")
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredHeight: overviewScroll.narrowOverview ? 204 :
                            (appSidebar.horizontalNavigation || window.height < 800 ? 184 : 208)
                        color: designTokens.grandTourNavy
                        border.color: designTokens.grandTourNavy
                        border.width: 1
                        radius: 10
                        clip: true
                        Accessible.role: Accessible.Grouping
                        Accessible.name: !rentalsModel.snapshotAvailable
                            ? "Overview: rental snapshot unavailable"
                            : needsAttention
                            ? "Return exception for contract " + rentalsModel.oldestOverdueRentalId
                            : "Overview: no overdue returns"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 20
                            anchors.topMargin: appSidebar.horizontalNavigation || window.height < 800 ? 10 : 16
                            anchors.bottomMargin: appSidebar.horizontalNavigation || window.height < 800 ? 10 : 16
                            spacing: 20
                            // Grand Tour: editorial priority copy precedes reference media.
                            layoutDirection: Qt.LeftToRight
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 5
                                Label {
                                    text: !rentalsModel.snapshotAvailable
                                        ? "RENTAL SNAPSHOT UNAVAILABLE"
                                        : editorialOverviewHero.needsAttention
                                        ? "01 / PRIORITY ACTION"
                                        : "FLEET OPERATIONS  ·  LIVE SNAPSHOT"
                                    color: editorialOverviewHero.needsAttention ? "#A9C8FF" : "#CBD5E1"
                                    font.pixelSize: 11
                                    font.letterSpacing: 1
                                    font.weight: Font.DemiBold
                                }
                                Label {
                                    objectName: "overviewPriorityTitle"
                                    text: !rentalsModel.snapshotAvailable
                                        ? "Rental records cannot be verified."
                                        : editorialOverviewHero.needsAttention
                                        ? (rentalsModel.overdueCount === 1 ? "1 overdue rental." : rentalsModel.overdueCount + " rentals need attention.")
                                        : "Fleet status at a glance."
                                    font.pixelSize: !editorialOverviewHero.needsAttention
                                        ? (overviewScroll.narrowOverview ? 21 : (window.height < 800 ? 24 : 27))
                                        : (overviewScroll.narrowOverview ? 27 : (window.height < 800 ? 30 : 36))
                                    lineHeight: 1.0
                                    font.weight: Font.DemiBold
                                    color: "#FFFFFF"
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }
                                Label {
                                    text: !rentalsModel.snapshotAvailable
                                        ? "Check the read-only rental source before acting"
                                        : editorialOverviewHero.needsAttention
                                        ? (fleet.vehicleNames[editorialOverviewHero.overduePreview.vehicleId] ||
                                           ("Vehicle " + editorialOverviewHero.overduePreview.vehicleId)) +
                                          "  ·  " + editorialOverviewHero.overduePreview.rentalId +
                                          " / " + editorialOverviewHero.overduePreview.vehicleId
                                        : !fleet.snapshotAvailable ? "Fleet records unavailable" : fleet.availableCount + " vehicles ready for the next rental"
                                    color: "#F1F5F9"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                                Label {
                                    text: !rentalsModel.snapshotAvailable
                                        ? "Fleet availability remains independently readable"
                                        : editorialOverviewHero.needsAttention
                                        ? "Expected return: " +
                                          editorialOverviewHero.overduePreview.expectedReturnDate
                                        : "Current fleet and confirmed rental records"
                                    color: "#CBD5E1"
                                    font.pixelSize: 12
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                                Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Button {
                            id: overviewOverdueAction
                            objectName: "overviewReviewOverdue"
                            text: !rentalsModel.snapshotAvailable ? "Rental records unavailable"
                                : rentalsModel.oldestOverdueRentalId !== ""
                                ? "Review rental " + rentalsModel.oldestOverdueRentalId
                                : "No overdue returns"
                            Layout.minimumHeight: 44
                            enabled: editorialOverviewHero.needsAttention
                            visible: enabled
                            hoverEnabled: true
                            background: Rectangle {
                                radius: 6
                                color: !overviewOverdueAction.enabled
                                    ? designTokens.cobaltDisabled
                                    : overviewOverdueAction.down ? designTokens.cobaltPressed
                                    : overviewOverdueAction.hovered
                                      ? designTokens.cobaltHover : designTokens.cobaltAccent
                                border.color: overviewOverdueAction.activeFocus ? "#FFFFFF" : "transparent"
                                border.width: overviewOverdueAction.activeFocus ? 3 : 1
                            }
                            contentItem: Text {
                                text: overviewOverdueAction.text
                                color: overviewOverdueAction.enabled
                                    ? "#FFFFFF" : designTokens.cobaltMuted
                                font.bold: true
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                            }
                            activeFocusOnTab: true
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastOverviewQuickFocus = 2
                            }
                            Keys.onPressed: (event) => window.overviewQuickKey(event,2)
                            Accessible.name: "Review oldest overdue rental"
                            Accessible.description: "Select the oldest overdue active rental without changing its record"
                            onClicked: {
                                if (!rentalsModel.selectOldestOverdue())
                                    return
                                window.workspace = 2
                                Qt.callLater(function() {
                                    if (window.workspace !== 2)
                                        return
                                    rentalList.currentIndex = rentalsModel.selectedRow
                                    rentalList.positionViewAtIndex(rentalsModel.selectedRow, ListView.Contain)
                                    rentalList.forceActiveFocus(Qt.TabFocusReason)
                                })
                            }
                        }
                        Button {
                            id: overviewFleetButton
                            objectName: "overviewOpenFleet"
                            text: "Browse fleet"
                            Layout.minimumHeight: 44
                            hoverEnabled: true
                            background: Rectangle {
                                radius: 6
                                color: overviewFleetButton.hovered
                                       ? "#34445B" : "#232B36"
                                border.color: overviewFleetButton.activeFocus ? "#A9C8FF" : "#66758A"
                                border.width: overviewFleetButton.activeFocus ? 3 : 1
                            }
                            contentItem: Text {
                                text: overviewFleetButton.text
                                color: "#FFFFFF"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            activeFocusOnTab: true
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastOverviewQuickFocus = 1
                            }
                            Keys.onPressed: (event) => window.overviewQuickKey(event,1)
                            Accessible.name: "Browse fleet"
                            Accessible.description: "Open Fleet and focus its search field without changing records or selection"
                            onClicked: {
                                window.workspace = 1
                                // The source Overview action is hidden after routing.
                                // Arrive at a useful, visible Fleet keyboard target.
                                // Preserve the current Gallery/Table mode, filters,
                                // selected C++ vehicle ID and source records.
                                Qt.callLater(function() {
                                    if (window.workspace === 1 &&
                                            search.visible && search.enabled)
                                        search.forceActiveFocus(Qt.TabFocusReason)
                                })
                            }
                        }
                    }
                            }
                            Item {
                                id: overviewHeroPhotoBox
                                objectName: "overviewHeroPhotoBox"
                                Layout.preferredWidth: Math.max(250, editorialOverviewHero.width * (overviewScroll.narrowOverview ? 0.40 : 0.42))
                                Layout.minimumWidth: 180
                                Layout.fillHeight: true
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 10
                                    color: "#1B222C"
                                    border.color: "#394554"
                                    clip: true
                                    Image {
                                        id: overviewHeroPhoto
                                        objectName: "overviewHeroPhoto"
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: editorialOverviewHero.featuredVehicleId !== "" &&
                                                fleetPhotos.revision >= 0 &&
                                                fleetPhotos.hasPhoto(editorialOverviewHero.featuredVehicleId)
                                            ? "image://fleetphotos/" +
                                              editorialOverviewHero.featuredVehicleId +
                                              "?v=" + fleetPhotos.revision : ""
                                        asynchronous: true
                                        // Preserve the full model reference inside the approved matte.
                                        fillMode: Image.PreserveAspectFit
                                        visible: status === Image.Ready && source !== ""
                                        Accessible.ignored: true
                                    }
                                    VehicleSilhouette {
                                        anchors.centerIn: parent
                                        scale: window.height < 800 ? 0.8 : 1.1
                                        vehicleType: "Car"
                                        visible: !overviewHeroPhoto.visible
                                    }
                                    Label {
                                        visible: overviewHeroPhoto.visible
                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.margins: 8
                                        text: "MODEL REFERENCE / NOT A UNIT PHOTO"
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                        color: "#17324D"
                                        padding: 4
                                        background: Rectangle {
                                            color: "#F6F8FA"
                                            radius: 5
                                        }
                                    }
                                }
                            }
                        }
                    }
                    }
                    Rectangle {
                        objectName: "overviewMetricStrip"
                        Layout.fillWidth: true
                        implicitHeight: metricGrid.implicitHeight + 2
                        color: "transparent"
                        radius: 0
                        clip: true
                    GridLayout {
                        id: metricGrid
                        objectName: "overviewMetricGrid"
                        anchors.fill: parent
                        anchors.margins: 1
                        columns: overviewScroll.narrowOverview ? 2 : 4
                        rowSpacing: 8
                        columnSpacing: 8
                        OverviewMetricCard {
                            objectName: "overviewTotalCard"
                            metricLabel: "Total vehicles"
                            value: fleet.snapshotAvailable ? String(fleet.totalCount) : "Unavailable"
                            note: fleet.snapshotAvailable ? fleet.carCount + " cars · " + fleet.motorcycleCount + " motorcycles" : "Fleet read unavailable"
                            metricIcon: "car-front"
                            accent: designTokens.cobaltInk
                            // Match the proven compact typography to the tighter
                            // horizontal-shell card; leave four pixels extra for desktop font metrics.
                            compact: appSidebar.horizontalNavigation || window.height < 800
                            Layout.preferredHeight: appSidebar.horizontalNavigation ? 84 : window.height < 800 ? 80 : 91
                        }
                        OverviewMetricCard {
                            objectName: "overviewAvailableCard"
                            metricLabel: "Available vehicles"
                            value: fleet.snapshotAvailable ? String(fleet.availableCount) : "Unavailable"
                            note: !fleet.snapshotAvailable ? "Fleet read unavailable" : fleet.totalCount > 0
                                ? Math.round(100 * fleet.availableCount / fleet.totalCount) +
                                  "% of fleet ready"
                                : "No fleet vehicles"
                            metricIcon: "layers"
                            accent: designTokens.cobaltAccent
                            // Match the proven compact typography to the tighter
                            // horizontal-shell card; leave four pixels extra for desktop font metrics.
                            compact: appSidebar.horizontalNavigation || window.height < 800
                            Layout.preferredHeight: appSidebar.horizontalNavigation ? 84 : window.height < 800 ? 80 : 91
                        }
                        OverviewMetricCard {
                            objectName: "overviewActiveCard"
                            metricLabel: "Active rentals"
                            value: rentalsModel.snapshotAvailable ? String(rentalsModel.activeCount) : "Unavailable"
                            note: "Confirmed contracts"
                            metricIcon: "key-round"
                            accent: designTokens.cobaltInk
                            // Match the proven compact typography to the tighter
                            // horizontal-shell card; leave four pixels extra for desktop font metrics.
                            compact: appSidebar.horizontalNavigation || window.height < 800
                            Layout.preferredHeight: appSidebar.horizontalNavigation ? 84 : window.height < 800 ? 80 : 91
                        }
                        OverviewMetricCard {
                            objectName: "overviewValueCard"
                            metricLabel: "Active booked value"
                            value: rentalsModel.snapshotAvailable ? (rentalsModel.activeBookedValueText === "Unavailable" ? "Unavailable" : "R " + rentalsModel.activeBookedValueText) : "Unavailable"
                            note: "Contract value, not payments"
                            metricIcon: "database"
                            accent: designTokens.cobaltAccent
                            // Match the proven compact typography to the tighter
                            // horizontal-shell card; leave four pixels extra for desktop font metrics.
                            compact: appSidebar.horizontalNavigation || window.height < 800
                            Layout.preferredHeight: appSidebar.horizontalNavigation ? 84 : window.height < 800 ? 80 : 91
                        }
                    }
                    }
                        OverviewAvailabilityPanel {
                            objectName: "overviewAvailabilityPanel"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 290
                            Layout.preferredHeight: overviewScroll.narrowOverview ? 174 : (window.height < 800 ? 96 : 104)
                            total: fleet.totalCount
                            available: fleet.availableCount
                            rented: fleet.rentedCount
                            retired: fleet.retiredCount
                             maintenance: fleet.maintenanceCount
                            carCount: fleet.carCount
                            motorcycleCount: fleet.motorcycleCount
                            dueToday: rentalsModel.dueTodayCount
                            history: rentalsModel.historyCount
                            oldestOverdueId: rentalsModel.oldestOverdueRentalId
                            fleetSnapshotAvailable: fleet.snapshotAvailable
                            rentalSnapshotAvailable: rentalsModel.snapshotAvailable
                            bookedValue: rentalsModel.activeBookedValue
                            compact: window.height < 800
                        }
                    Label {
                        objectName: "overviewDemoDisclosure"
                        text: "Booked value reflects contract totals, not collected payments."
                        color: designTokens.cobaltMuted; wrapMode: Text.WordWrap
                    }
                    GridLayout {
                        id: overviewInsightGrid
                        objectName: "overviewInsightGrid"
                        Layout.fillWidth: true
                        columns: overviewScroll.narrowOverview ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 12
                    Rectangle {
                        objectName: "overviewRecentPanel"
                        Layout.alignment: Qt.AlignTop
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: overviewScroll.narrowOverview ? overviewScroll.width : (overviewScroll.width - 12) * 0.60
                        Layout.maximumWidth: Layout.preferredWidth
                        Layout.preferredHeight: Math.max(184, recentContent.implicitHeight + 24)
                        clip: true
                        radius: 10
                        color: "white"
                        border.color: designTokens.cobaltBorder
                        ColumnLayout {
                            id: recentContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Label {
                                    text: "Recent contracts"
                                    font.pixelSize: 20
                                    font.weight: Font.DemiBold
                                    color: designTokens.cobaltInk
                                    Layout.fillWidth: true
                                }
                        Button {
                            id: overviewActiveButton
                            objectName: "overviewOpenActive"
                            enabled: rentalsModel.snapshotAvailable
                            text: "VIEW ACTIVE"
                            Layout.minimumHeight: 44
                            Layout.preferredWidth: 127
                            hoverEnabled: true
                            background: Rectangle {
                                radius: 6
                                color: overviewActiveButton.hovered ? designTokens.cobaltSelection : "transparent"
                                border.color: overviewActiveButton.activeFocus ? designTokens.cobaltAccent : "transparent"
                                border.width: overviewActiveButton.activeFocus ? 3 : 0
                            }
                            // Use the bundled vector icon.
                            contentItem: RowLayout {
                                spacing: 3
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: overviewActiveButton.text
                                    color: overviewActiveButton.enabled ? designTokens.cobaltAccent : designTokens.cobaltMuted
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    Layout.alignment: Qt.AlignVCenter
                                }
                                R2LucideIcon {
                                    objectName: "overviewActiveChevron"
                                    iconName: "chevron-right"
                                    tone: "emerald"
                                    Layout.preferredWidth: 15
                                    Layout.preferredHeight: 15
                                    Layout.alignment: Qt.AlignVCenter
                                    Accessible.ignored: true
                                }
                                Item { Layout.fillWidth: true }
                            }
                            activeFocusOnTab: true
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastOverviewQuickFocus = 0
                            }
                            Keys.onPressed: (event) => window.overviewQuickKey(event,0)
                            Accessible.name: "Review active rentals"
                            Accessible.description: "Open the existing Active filter without modifying a contract"
                            onClicked: {
                                rentalsModel.statusFilter = "Active"
                                window.workspace = 2
                                Qt.callLater(function() {
                                    if (window.workspace === 2) {
                                        const activeFilter = rentalStatusRepeater.itemAt(1)
                                        if (activeFilter)
                                            activeFilter.forceActiveFocus(Qt.TabFocusReason)
                                    }
                                })
                            }
                        }
                            }
                            Label {
                                text: "Ordered by start date · Booked amounts are not payments."
                                font.pixelSize: 11
                                color: designTokens.cobaltMuted
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                            Label {
                                objectName: "overviewRecentEmpty"
                                visible: !rentalsModel.snapshotAvailable || rentalsModel.recentActivities.length === 0
                                text: rentalsModel.snapshotAvailable ? "No rental contracts yet." : "Rental records unavailable."
                                color: designTokens.cobaltMuted
                                Accessible.name: text
                            }
                            Repeater {
                                id: overviewRecentRepeater
                                model: rentalsModel.snapshotAvailable ? rentalsModel.recentActivities : []
                                delegate: Button {
                                    required property var modelData
                                    required property int index
                                    objectName: "overviewRecentRow" + index
                                    activeFocusOnTab: true
                                    Keys.onPressed: (event) => window.overviewRecentKey(event,index)
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Layout.minimumHeight: window.height < 800 ? 48 : 55
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 4
                                        color: parent.activeFocus ? designTokens.cobaltSelection :
                                               parent.hovered ? designTokens.cobaltSelection : designTokens.canvas
                                        border.color: parent.activeFocus ? designTokens.cobaltAccent : "transparent"
                                        border.width: parent.activeFocus ? 2 : 0
                                    }
                                    contentItem: RowLayout {
                                        spacing: 9
                                        Label {
                                            text: modelData.rentalId
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: designTokens.cobaltInk
                                            Layout.preferredWidth: 50
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: 3
                                            Label {
                                                objectName: "overviewRecentVehicleName" + index
                                                text: fleet.vehicleNames[modelData.vehicleId] ||
                                                      ("Vehicle " + modelData.vehicleId)
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: designTokens.cobaltInk
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            Label {
                                                text: "Started " + modelData.startDate
                                                font.pixelSize: 11
                                                color: designTokens.cobaltMuted
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 84
                                            Layout.preferredHeight: 25
                                            radius: 13
                                            color: modelData.status === "Active" ? designTokens.cobaltSuccessSoft :
                                                   modelData.status === "Returned" ? "#EAF1FF" :
                                                   designTokens.quietSurface
                                            Label {
                                                anchors.centerIn: parent
                                                text: modelData.status.toUpperCase()
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                                color: modelData.status === "Active" ? designTokens.cobaltSuccess :
                                                       modelData.status === "Returned" ?
                                                       designTokens.rented : ink
                                            }
                                        }
                                        Label {
                                            objectName: "overviewRecentAmount" + index
                                            // Group only the visible contract amount;
                                            // the spoken accessible rental-row name
                                            // and authoritative C++ money stay unchanged.
                                            text: window.exactMoney(rentalsModel.amountText(modelData.rentalId,false))
                                            color: designTokens.cobaltInk
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            Layout.preferredWidth: 108
                                            horizontalAlignment: Text.AlignRight
                                            elide: Text.ElideRight
                                        }
                                    }
                                    text: modelData.rentalId + "  ·  " + modelData.vehicleId +
                                          "  ·  " + modelData.startDate + "  ·  " + modelData.status +
                                          "  ·  R " + rentalsModel.amountText(modelData.rentalId,false)
                                    Accessible.name: "Review rental " + modelData.rentalId +
                                                     ", " + (fleet.vehicleNames[modelData.vehicleId] ||
                                                       ("Vehicle " + modelData.vehicleId)) +
                                                     ", vehicle ID " + modelData.vehicleId +
                                                     ", started " + modelData.startDate +
                                                     ", " + modelData.status +
                                                     ", booked value R " +
                                                     rentalsModel.amountText(modelData.rentalId,false)
                                    Accessible.description: "View contract in Rentals without changing it"
                                    onActiveFocusChanged: {
                                        if (activeFocus) {
                                            const top = mapToItem(overviewContent, 0, 0).y
                                            overviewScroll.contentY = Math.max(0,
                                                Math.min(top - 18,
                                                    overviewScroll.contentHeight - overviewScroll.height))
                                        }
                                    }
                                    onClicked: {
                                        if (!rentalsModel.locateById(modelData.rentalId))
                                            return
                                        window.workspace = 2
                                        Qt.callLater(function() {
                                            if (window.workspace === 2 && rentalsModel.selectedRow >= 0) {
                                                rentalList.currentIndex = rentalsModel.selectedRow
                                                rentalList.positionViewAtIndex(rentalsModel.selectedRow,
                                                                               ListView.Contain)
                                                rentalList.forceActiveFocus(Qt.TabFocusReason)
                                            }
                                        })
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        objectName: "overviewReadyPanel"
                        Layout.alignment: Qt.AlignTop
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: overviewScroll.narrowOverview ? overviewScroll.width : (overviewScroll.width - 12) * 0.40
                        Layout.maximumWidth: Layout.preferredWidth
                        Layout.preferredHeight: Math.max(184, readyContent.implicitHeight + 24)
                        radius: 10
                        color: "white"
                        border.color: designTokens.cobaltBorder
                        clip: true
                        ColumnLayout {
                            id: readyContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 3
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Label {
                                    text: "Ready for the road"
                                    font.pixelSize: 20
                                    font.weight: Font.DemiBold
                                    color: designTokens.cobaltInk
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                                Button {
                                    id: overviewReadyFleetAction
                                    objectName: "overviewReadyFleetAction"
                                    text: "SEE FLEET"
                                    Layout.preferredWidth: 108
                                    Layout.minimumHeight: 44
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    padding: 0
                                    Accessible.name: "See all fleet vehicles"
                                    Accessible.description: "Open Fleet gallery without changing any vehicle record"
                                    background: Rectangle {
                                        radius: 6
                                        color: overviewReadyFleetAction.hovered
                                            ? designTokens.cobaltSelection : "transparent"
                                        border.width: overviewReadyFleetAction.activeFocus ? 2 : 0
                                        border.color: overviewReadyFleetAction.activeFocus
                                            ? designTokens.cobaltAccent : "transparent"
                                    }
                                    contentItem: RowLayout {
                                        spacing: 3
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: overviewReadyFleetAction.text
                                            color: designTokens.cobaltAccent
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            Layout.alignment: Qt.AlignVCenter
                                        }
                                        R2LucideIcon {
                                            objectName: "overviewReadyFleetActionChevron"
                                            iconName: "chevron-right"
                                            tone: "emerald"
                                            Layout.preferredWidth: 15
                                            Layout.preferredHeight: 15
                                            Layout.alignment: Qt.AlignVCenter
                                            Accessible.ignored: true
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                    onClicked: {
                                        window.gallery = true
                                        window.workspace = 1
                                        // A visible Fleet focus target after keyboard routing.
                                        Qt.callLater(function() {
                                            if (window.workspace === 1)
                                                fleetStatusCombo.forceActiveFocus(Qt.TabFocusReason)
                                        })
                                    }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            Label {
                                text: fleet.snapshotAvailable ? "No vehicles currently available." : "Fleet records unavailable."
                                visible: fleet.availableHighlights.length === 0
                                color: designTokens.cobaltMuted
                                font.pixelSize: 12
                            }
                            Repeater {
                                id: overviewReadyRepeater
                                model: fleet.availableHighlights
                                delegate: EditorialVehiclePreview {
                                    objectName: "overviewReadyVehicle" + index
                                    vehicleId: modelData.vehicleId
                                    vehicleName: modelData.displayName
                                    vehicleType: modelData.vehicleType
                                    dailyRate: modelData.dailyRate
                                    dailyRateText: modelData.dailyRateText
                                    photoRevision: fleetPhotos.revision
                                    hasPhoto: fleetPhotos.revision >= 0 &&
                                              fleetPhotos.hasPhoto(modelData.vehicleId)
                                    compact: window.height < 800
                                    onSelected: (vehicleId) => {
                                        fleet.query = ""
                                        fleet.status = "All"
                                        window.gallery = true
                                        fleet.selectById(vehicleId)
                                        window.workspace = 1
                                        // The clicked Overview preview becomes hidden
                                        // on route. Move keyboard focus onto the
                                        // same C++ selected Fleet gallery record.
                                        Qt.callLater(function() {
                                            if (window.workspace !== 1 || !window.gallery)
                                                return
                                            const selectedRow = fleet.selectedVisibleIndex()
                                            if (selectedRow < 0)
                                                return
                                            galleryView.currentIndex = selectedRow
                                            galleryView.positionViewAtIndex(
                                                selectedRow, GridView.Contain)
                                            galleryView.forceActiveFocus(Qt.TabFocusReason)
                                        })
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: designTokens.cobaltBorder }
                            Label {
                                text: !fleet.snapshotAvailable ? "Fleet records unavailable" : Math.min(2, fleet.availableCount) + " shown · " +
                                      fleet.availableCount + " currently available"
                                color: designTokens.cobaltMuted
                                font.pixelSize: 11
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }
                    }
                    }
                }

                ColumnLayout {
                    id: fleetWorkspacePage
                    objectName: "grandTourFleetWorkspace"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    // A persistent contextual booking strip on full-size desktops.
                    // At smaller sizes retain the tested scrollable inspector route.
                    readonly property bool dockedBooking: window.width >= 1430 && window.height >= 800
                RowLayout {
                    id: fleetWorkspaceRow
                    objectName: "fleetWorkspaceRow"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12
                    readonly property bool narrowFleet: width < 900
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.minimumWidth: 360
                        spacing: 8
                        ColumnLayout {
                            objectName: "fleetToolbar"
                            Layout.fillWidth: true
                            spacing: 5
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                ComboBox {
                                    id: fleetStatusCombo
                                    objectName: "fleetStatusCombo"
                                    activeFocusOnTab: true
                                    Layout.preferredWidth: fleetWorkspaceRow.narrowFleet ? 108 : 138
                                    Layout.minimumHeight: 44
                                    background: Rectangle {
                                        radius: 6
                                        color: "#FFFFFF"
                                        border.color: fleetStatusCombo.activeFocus ? designTokens.cobaltAccent : "#788492"
                                        border.width: fleetStatusCombo.activeFocus ? 3 : 1
                                    }
                                    model: operationsActions.supported ? ["All", "Available", "Rented", "Maintenance", "Retired"] : primarySqliteWorkspace ? ["All", "Available", "Rented", "Retired"] : ["All", "Available", "Rented"]
                                    Connections {
                                        target: fleet
                                        function onStatusChanged() {
                                            const index = fleetStatusCombo.find(fleet.status)
                                            if(index >= 0 && fleetStatusCombo.currentIndex !== index)
                                                fleetStatusCombo.currentIndex = index
                                        }
                                    }
                                    // Only LEFT/RIGHT when the native popup is closed:
                                    // Up/Down, Enter and popup selection stay native.
                                    Keys.priority: Keys.BeforeItem
                                    Keys.onPressed: (event) => {
                                        if (event.modifiers !== Qt.NoModifier ||
                                                (fleetStatusCombo.popup && fleetStatusCombo.popup.visible)) return
                                        if (event.key === Qt.Key_Right &&
                                                window.focusEnabled(fleetSortCombo))
                                            event.accepted = true
                                        else if (event.key === Qt.Key_Left && window.focusSidebar())
                                            event.accepted = true
                                    }
                                    Accessible.name: "Filter fleet status"
                                    onActivated: fleet.status = currentText
                                }
                                ComboBox {
                                    id: fleetSortCombo
                                    objectName: "fleetSortCombo"
                                    activeFocusOnTab: true
                                    Layout.preferredWidth: fleetWorkspaceRow.narrowFleet ? 90 : 116
                                    Layout.minimumHeight: 44
                                    background: Rectangle {
                                        radius: 6
                                        color: "#FFFFFF"
                                        border.color: fleetSortCombo.activeFocus ? designTokens.cobaltAccent : "#788492"
                                        border.width: fleetSortCombo.activeFocus ? 3 : 1
                                    }
                                    model: ["Name", "Rate"]
                                    Keys.priority: Keys.BeforeItem
                                    Keys.onPressed: (event) => {
                                        if (event.modifiers !== Qt.NoModifier ||
                                                (fleetSortCombo.popup && fleetSortCombo.popup.visible)) return
                                        if (event.key === Qt.Key_Left &&
                                                window.focusEnabled(fleetStatusCombo))
                                            event.accepted = true
                                        else if (event.key === Qt.Key_Right &&
                                                 window.focusEnabled(search))
                                            event.accepted = true
                                    }
                                    Accessible.name: "Sort fleet"
                                    onActivated: fleet.sortBy = currentText
                                }                                AccessibleTextField {
                                    id: search
                                    fieldPurpose: "Search fleet"
                                    objectName: "fleetSearchField"
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: fleetWorkspaceRow.narrowFleet ? 104 : 150
                                    placeholderText: "Search make, model or vehicle ID"
                                    leftPadding: 36
                                    background: Rectangle {
                                        radius: 9
                                        color: designTokens.surface
                                        border.color: search.activeFocus ? designTokens.cobaltAccent : designTokens.inputBorder
                                        border.width: search.activeFocus ? 3 : 1
                                        SidebarGlyph {
                                            kind: "search"
                                            glyphColor: designTokens.ink
                                            width: 17; height: 17
                                            x: 11
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    text: fleet.query
                                    onTextEdited: fleet.query = text
                                    Keys.onPressed: (event) => {
                                        if (event.modifiers !== Qt.NoModifier ||
                                                inputMethodComposing) return
                                        // At the empty-field boundary, Left enters the
                                        // visible Name -> All filter group. Nonempty text
                                        // retains Qt's native caret movement.
                                        if (event.key === Qt.Key_Left && text.length === 0 &&
                                                cursorPosition === 0 && selectedText.length === 0 &&
                                                window.focusEnabled(fleetSortCombo)) {
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Down &&
                                                window.focusEnabled(window.gallery
                                                  ? fleetGalleryToggle : fleetTableToggle)) {
                                            event.accepted = true
                                        }
                                    }
                                }

                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    objectName: "fleetCollectionHeading"
                                    text: fleetWorkspaceRow.narrowFleet ? "Fleet" : "Fleet catalogue"
                                    Layout.minimumWidth: 0
                                    elide: Text.ElideRight
                                    color: designTokens.cobaltInk
                                    font.pixelSize: window.height < 800 ? 18 : 21
                                    font.weight: Font.DemiBold
                                }
                                Label {
                                    objectName: "fleetShownCount"
                                    text: "(" + (window.gallery ? galleryView.count : tableView.count) + " shown)"
                                    color: designTokens.cobaltMuted
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                RowLayout {
                                    // Badges duplicate the authoritative Fleet
                                    // snapshot and must not force gallery overflow.
                                    visible: fleet.snapshotAvailable && window.width >= 1650
                                    spacing: 6
                                    Layout.preferredWidth: visible ? implicitWidth : 0
                                    Rectangle {
                                        implicitWidth: 102
                                        implicitHeight: 27
                                        radius: 13
                                        color: designTokens.cobaltSuccessSoft
                                        Label {
                                            anchors.centerIn: parent
                                            text: fleet.availableCount + " AVAILABLE"
                                            color: designTokens.cobaltSuccess
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            Accessible.name: fleet.availableCount + " fleet vehicles available"
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: 88
                                        implicitHeight: 27
                                        radius: 13
                                        color: "#EAF1FF"
                                        Label {
                                            anchors.centerIn: parent
                                            text: fleet.rentedCount + " RENTED"
                                            color: designTokens.rented
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            Accessible.name: fleet.rentedCount + " vehicles rented"
                                        }
                                    }
                                }
                                Button {
                                    id: fleetGalleryToggle
                                    objectName: "fleetGalleryToggle"
                                    text: "Gallery"
                                    Keys.onPressed: (event) => window.fleetViewToggleKey(event,true)
                                    property bool visuallySelected: window.gallery
                                    Layout.minimumHeight: 44
                                    Layout.preferredWidth: fleetWorkspaceRow.narrowFleet ? 76 : 102
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: window.gallery ? designTokens.cobaltSelection :
                                               (parent.hovered ? designTokens.cobaltSelection : "#FFFFFF")
                                        border.width: window.gallery || parent.activeFocus ? 2 : 1
                                        border.color: parent.activeFocus ? designTokens.cobaltAccent : window.gallery ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    }
                                    contentItem: Text {
                                        text: parent.text
                                        color: designTokens.cobaltInk
                                        font.bold: window.gallery
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    onClicked: {
                                        window.gallery = true
                                        galleryView.forceActiveFocus(Qt.OtherFocusReason)
                                    }
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: "Fleet gallery view"
                                    Accessible.checkable: true
                                    Accessible.checked: window.gallery
                                    Accessible.description: "Choose the vehicle gallery presentation"
                                }
                                Button {
                                    id: fleetTableToggle
                                    objectName: "fleetTableToggle"
                                    text: "Table"
                                    Keys.onPressed: (event) => window.fleetViewToggleKey(event,false)
                                    property bool visuallySelected: !window.gallery
                                    Layout.minimumHeight: 44
                                    Layout.preferredWidth: fleetWorkspaceRow.narrowFleet ? 68 : 94
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: !window.gallery ? designTokens.cobaltSelection :
                                               (parent.hovered ? designTokens.cobaltSelection : "#FFFFFF")
                                        border.width: !window.gallery || parent.activeFocus ? 2 : 1
                                        border.color: parent.activeFocus ? designTokens.cobaltAccent : !window.gallery ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    }
                                    contentItem: Text {
                                        text: parent.text
                                        color: designTokens.cobaltInk
                                        font.bold: !window.gallery
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    onClicked: {
                                        window.gallery = false
                                        tableView.forceActiveFocus(Qt.OtherFocusReason)
                                    }
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: "Fleet table view"
                                    Accessible.checkable: true
                                    Accessible.checked: !window.gallery
                                    Accessible.description: "Choose the vehicle table presentation"
                                }
                                Item { Layout.fillWidth: true }
                                Button {
                                    id: fleetAddButton
                                    objectName: "fleetAddButton"
                                    text: "Add vehicle"
                                    Layout.minimumHeight: 44
                                    Layout.preferredWidth: fleetWorkspaceRow.narrowFleet ? 96 : 124
                                    hoverEnabled: true
                                    enabled: fleetAdmin.canAdd && fleet.snapshotAvailable
                                    background: Rectangle {
                                        radius: 6
                                        color: !fleetAddButton.enabled ? designTokens.disabledSurface :
                                               fleetAddButton.hovered || fleetAddButton.down ?
                                               designTokens.cobaltSelection : designTokens.surface
                                        border.width: fleetAddButton.activeFocus ? 3 : 1
                                        border.color: fleetAddButton.activeFocus ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    }
                                    contentItem: Text {
                                        text: fleetAddButton.text
                                        font.bold: true
                                        color: fleetAddButton.enabled ? navy : designTokens.disabledInk
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    activeFocusOnTab: true
                                    Accessible.name: "Add a car or motorcycle"
                                    Accessible.description: fleetAdmin.canAdd
                                        ? "Opens the vehicle creation form for this session"
                                        : "Vehicle creation is unavailable in this saved session"
                                    onClicked: fleetAddDialog.open()
                                }
                            }
                            Label {
                                objectName: "fleetSnapshotSummary"
                                Layout.fillWidth: true
                                color: designTokens.cobaltMuted
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                text: !fleet.snapshotAvailable ? "Fleet records unavailable. Reopen the workspace to retry." : fleet.totalCount === 0
                                    ? "No fleet vehicles"
                                    : "Fleet snapshot: " + fleet.carCount + " cars · " +
                                      fleet.motorcycleCount + " motorcycles · " +
                                      fleet.rentedCount + " of " + fleet.totalCount +
                                      " currently rented" + (fleet.retiredCount > 0 ? " · " + fleet.retiredCount + " retired" : "") + (fleet.maintenanceCount > 0 ? " · " + fleet.maintenanceCount + " maintenance" : "")
                                Accessible.name: text
                                Accessible.description: "Current rental occupancy, not historical fleet utilisation or collected revenue"
                            }
                            DomainMessage {
                                objectName: "fleetAddMessage"
                                text: window.photoChangeNotice !== ""
                                      ? window.photoChangeNotice : fleetAdmin.lastMessage
                                visible: text !== ""
                            }
                        }

                        StackLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            currentIndex: window.gallery ? 0 : 1
                            GridView {
                                id: galleryView
                                objectName: "fleetGallery"
                                clip: true
                                activeFocusOnTab: true
                                keyNavigationEnabled: false
                                Accessible.name: "Fleet Gallery. Arrow keys change vehicles."
                                Accessible.role: Accessible.List
                                Keys.onPressed: (event) => window.handleVehicleArrow(event)
                                onActiveFocusChanged: {
                                    if (activeFocus) {
                                        const selected = fleet.selectedVisibleIndex()
                                        currentIndex = selected >= 0 ? selected : 0
                                        if (selected === 0) {
                                            Qt.callLater(function() {
                                                if (galleryView.activeFocus &&
                                                    galleryView.currentIndex === 0)
                                                    galleryView.positionViewAtBeginning()
                                            })
                                        }
                                    }
                                }
                                model: fleet.visibleModel
                                // Initial first selection stays visible at the top.
                                // Operators remain free to scroll afterward.
                                Component.onCompleted: Qt.callLater(function() {
                                    if (galleryView.count > 0 && galleryView.currentIndex <= 0)
                                        galleryView.positionViewAtBeginning()
                                })
                                // Use actual gallery width, including space recovered by
                                // the horizontal wide shell. Compact remains two columns.
                                readonly property bool featuredResult: fleetWorkspacePage.dockedBooking && count === 1
                                readonly property int collectionColumns: featuredResult ? 1 :
                                    window.width < 1430 ? 2 : width >= 960 ? 4 : 3
                                cellWidth: width / collectionColumns
                                // A single actual result earns a larger reference stage.
                                cellHeight: featuredResult ? 360 : window.height < 800 ? 232 :
                                    Math.max(232, Math.min(252, Math.floor(height / 2)))
                                ScrollBar.vertical: ScrollBar {}
                                Column {
                                    objectName: "fleetGalleryEmpty"
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width - 28, 420)
                                    spacing: 12
                                    visible: galleryView.count === 0
                                    Label {
                                        width: parent.width
                                        text: !fleet.snapshotAvailable ? "Fleet unavailable" : fleet.totalCount === 0 ? "No fleet vehicles yet" :
                                              "No vehicles match this search"
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 19
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                    }
                                    Label {
                                        width: parent.width
                                        text: !fleet.snapshotAvailable ? "Reopen the workspace to retry. Existing records are retained." : fleet.totalCount === 0
                                            ? "Add a vehicle to begin managing the fleet."
                                            : "Try another name or show all availability states."
                                        color: designTokens.cobaltMuted
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                    }
                                    Button {
                                        objectName: "fleetClearGalleryFilters"
                                        visible: fleet.totalCount > 0
                                        text: "Clear search and filters"
                                        activeFocusOnTab: true
                                        onClicked: {
                                            fleet.query = ""
                                            fleet.status = "All"
                                            fleetStatusCombo.currentIndex = 0
                                            search.forceActiveFocus(Qt.OtherFocusReason)
                                        }
                                    }
                                }
                                delegate: Button {
                                    id: vehicleCard
                                    objectName: "fleetGalleryCard"
                                    required property int index
                                    required property string vehicleId
                                    required property string displayName
                                    required property string vehicleType
                                    required property double dailyRate
                                    required property string dailyRateText
                                    required property bool available
                                    required property bool retired
                                     required property bool maintenance
                                    width: galleryView.featuredResult
                                        ? Math.min(600, galleryView.cellWidth - 12)
                                        : galleryView.cellWidth - 12
                                    height: galleryView.featuredResult ? 346 : window.height < 800 ? 224 :
                                        galleryView.cellHeight - 8
                                    activeFocusOnTab: false
                                    Accessible.role: Accessible.ListItem
                                    Accessible.name: (fleet.selectedId === vehicleId ? "Selected vehicle " : "Vehicle ")
                                                    + displayName + ", " + vehicleId
                                                    + (retired ? ", retired" : maintenance ? ", maintenance" : available ? ", available" : ", rented")
                                                    + ", daily rate R " + dailyRateText
                                    hoverEnabled: true
                                    onClicked: {
                                        galleryView.currentIndex = index
                                        fleet.selectById(vehicleId)
                                        galleryView.forceActiveFocus(Qt.MouseFocusReason)
                                    }
                                    background: FocusFrame {
                                        hovered: vehicleCard.hovered
                                        cornerRadius: 6
                                        cobaltStyle: true
                                        objectName: "fleetGalleryFocus"
                                        keyboardFocused: galleryView.activeFocus &&
                                                         galleryView.currentIndex === vehicleCard.index
                                        selected: fleet.selectedId === vehicleCard.vehicleId
                                    }
                                    contentItem: ColumnLayout {
                                        spacing: window.height < 800 || galleryView.cellHeight < 244 ? 3 : 5
                                        anchors.margins: window.height < 800 || galleryView.cellHeight < 244 ? 6 : 10
                                        Rectangle {
                                            Layout.fillWidth: true
                                            // Reserve a 21px disclosure footer independently of the photo.
                                            // Compact photo height must remain >=108px.
                                            Layout.minimumHeight: 129
                                            Layout.preferredHeight: galleryView.featuredResult ? 244 :
                                                window.height < 800 || galleryView.cellHeight < 244 ? 133 : 146
                                            objectName: "fleetCardMediaStage"
                                            color: cardPhoto.visible ? designTokens.grandTourPhotoMatte : designTokens.canvas
                                            radius: 5
                                            clip: true
                                            Image {
                                                id: cardPhoto
                                                objectName: "vehicleCardPhoto"
                                                anchors.fill: parent
                                                anchors.bottomMargin: 21
                                                // A source is not a decoded image; fallback stays visible until Ready.

                                                readonly property bool photoAvailable:

                                                    fleetPhotos.revision >= 0 &&

                                                    fleetPhotos.hasPhoto(vehicleCard.vehicleId)

                                                source: photoAvailable

                                                    ? "image://fleetphotos/" + vehicleCard.vehicleId

                                                      + "?v=" + fleetPhotos.revision : ""

                                                visible: photoAvailable && status === Image.Ready
                                                // Keep the entire reference inside its approved matte.
                                                fillMode: Image.PreserveAspectFit
                                                cache: false
                                                Accessible.name: "Illustrative photo for " + vehicleCard.displayName
                                            }
                                            VehicleSilhouette {
                                                id: vehicleArt
                                                objectName: "vehicleCardArt"
                                                anchors.centerIn: parent
                                                // Reserve space for the textual motorcycle identity.
                                                // The vector remains make-neutral, never a stock photo.
                                                anchors.verticalCenterOffset:
                                                    vehicleCard.vehicleType === "Motorcycle" ? -22 : -10
                                                visible: !cardPhoto.visible
                                                vehicleType: vehicleCard.vehicleType
                                                width: 164
                                                height: 74
                                            }
                                            Label {
                                                objectName: "fleetGalleryFallbackModelLabel"
                                                anchors.bottom: parent.bottom
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.bottomMargin: 25
                                                visible: !cardPhoto.visible &&
                                                    vehicleCard.vehicleType === "Motorcycle"
                                                text: vehicleCard.displayName
                                                width: Math.min(implicitWidth, parent.width - 12)
                                                elide: Text.ElideRight
                                                font.pixelSize: 11
                                                font.bold: true
                                                color: designTokens.cobaltInk
                                                padding: 3
                                                z: 1
                                                Accessible.name: "Generic motorcycle illustration for " + text
                                                Accessible.description:
                                                    "The label identifies the vehicle model; this illustration is not model-specific"
                                                background: Rectangle {
                                                    color: "#F3FFFFFF"
                                                    radius: 5
                                                }
                                            }
                                            // Every card must state whether its media is a decoded
                                            // reference picture or neutral non-photographic artwork.
                                            // A loading/failed image never masquerades as a photo.
                                            Label {
                                                objectName: "fleetGalleryMediaStatus"
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: 21
                                                leftPadding: 7
                                                verticalAlignment: Text.AlignVCenter
                                                font.pixelSize: 10
                                                font.bold: true
                                                text: cardPhoto.visible ? "Reference image" :
                                                    cardPhoto.status === Image.Loading ? "Loading image" :
                                                    cardPhoto.photoAvailable && cardPhoto.status === Image.Error ? "Image unavailable" : "Illustration"
                                                color: "#465363"
                                                Accessible.name: text
                                                Accessible.description: cardPhoto.visible
                                                    ? "Illustrative reference only, not the actual rental vehicle"
                                                    : "Generic vehicle artwork; no photograph is displayed"
                                                background: Rectangle {
                                                    color: designTokens.grandTourPhotoMatte
                                                }
                                            }
                                        }
                                        // Grand Tour: image-led collection; identity and exact rate follow the media.
                                        Label {
                                            objectName: "fleetCardIdentity"
                                            text: vehicleCard.displayName
                                            font.pixelSize: window.width < 1430 ? 16 : 18
                                            font.family: designTokens.shellFontFamily
                                            font.weight: Font.DemiBold
                                            color: designTokens.cobaltInk
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        Label {
                                            objectName: "fleetCardIdentityMeta"
                                            text: vehicleCard.vehicleId + "  ·  " + vehicleCard.vehicleType
                                            color: designTokens.cobaltMuted
                                            font.pixelSize: 11
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            Label {
                                                objectName: "fleetCardRate"
                                                // Presentation-only thousands separators;
                                                // C++ continues to own the daily rate.
                                                text: window.exactMoney(vehicleCard.dailyRateText)
                                                color: designTokens.cobaltInk
                                                // Consistent numerals support price comparison across cards.
                                                font.pixelSize: 16
                                                font.weight: Font.DemiBold
                                            }
                                            Label {
                                                text: "/ day"
                                                color: designTokens.cobaltMuted
                                                font.pixelSize: 11
                                            }
                                            Item { Layout.fillWidth: true }
                                            FleetStatusPill {
                                                objectName: "fleetCardStatusPill"
                                                available: vehicleCard.available
                                                retired: vehicleCard.retired
                                                 maintenance: vehicleCard.maintenance
                                            }
                                        }
                                    }
                                }
                            }
                            ListView {
                                id: tableView
                                objectName: "fleetTable"
                                clip: true
                                activeFocusOnTab: true
                                keyNavigationEnabled: false
                                Accessible.name: "Fleet Table. Up and Down select vehicles."
                                Accessible.role: Accessible.List
                                Keys.onPressed: (event) => window.handleVehicleArrow(event)
                                onActiveFocusChanged: {
                                    if (activeFocus) {
                                        const selected = fleet.selectedVisibleIndex()
                                        currentIndex = selected >= 0 ? selected : 0
                                    }
                                }
                                model: fleet.visibleModel
                                spacing: 6
                                // Column headers are part of the real scroll view,
                                // never an invented spreadsheet or separate screen.
                                header: Rectangle {
                                    objectName: "fleetTableHeader"
                                    width: tableView.width
                                    height: 42
                                    radius: 6
                                    color: designTokens.quietSurface
                                    border.color: designTokens.cobaltBorder
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 10
                                        Label {
                                            text: "VEHICLE"
                                            Layout.fillWidth: true
                                            color: designTokens.cobaltMuted; font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            text: "ID"
                                            Layout.preferredWidth: 70
                                            color: designTokens.cobaltMuted; font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            text: "TYPE"
                                            visible: tableView.width > 560
                                            Layout.preferredWidth: 76
                                            color: designTokens.cobaltMuted; font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            text: "RATE / DAY"
                                            Layout.preferredWidth: 110
                                            color: designTokens.cobaltMuted; font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            text: "STATUS"
                                            Layout.preferredWidth: 80
                                            color: designTokens.cobaltMuted; font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                                ScrollBar.vertical: ScrollBar {}
                                Column {
                                    objectName: "fleetTableEmpty"
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width - 28, 420)
                                    spacing: 12
                                    visible: tableView.count === 0
                                    Label {
                                        width: parent.width
                                        text: !fleet.snapshotAvailable ? "Fleet unavailable" : fleet.totalCount === 0 ? "No fleet vehicles yet" :
                                              "No vehicles match this search"
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 19
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                    }
                                    Label {
                                        width: parent.width
                                        text: !fleet.snapshotAvailable ? "Reopen the workspace to retry. Existing records are retained." : fleet.totalCount === 0
                                            ? "Add a vehicle to begin managing the fleet."
                                            : "Try another name or show all availability states."
                                        color: designTokens.cobaltMuted
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                    }
                                    Button {
                                        objectName: "fleetClearTableFilters"
                                        visible: fleet.totalCount > 0
                                        text: "Clear search and filters"
                                        activeFocusOnTab: true
                                        onClicked: {
                                            fleet.query = ""
                                            fleet.status = "All"
                                            fleetStatusCombo.currentIndex = 0
                                            search.forceActiveFocus(Qt.OtherFocusReason)
                                        }
                                    }
                                }
                                delegate: Button {
                                    id: vehicleRow
                                    objectName: "fleetTableRow"
                                    required property int index
                                    required property string vehicleId
                                    required property string displayName
                                    required property string vehicleType
                                    required property double dailyRate
                                    required property string dailyRateText
                                    required property bool available
                                    required property bool retired
                                     required property bool maintenance
                                    width: tableView.width
                                    height: 60
                                    leftPadding: 12
                                    rightPadding: 12
                                    activeFocusOnTab: false
                                    hoverEnabled: true
                                    onClicked: {
                                        tableView.currentIndex = index
                                        fleet.selectById(vehicleId)
                                        tableView.forceActiveFocus(Qt.MouseFocusReason)
                                    }
                                    Accessible.role: Accessible.ListItem
                                    Accessible.name: (fleet.selectedId === vehicleId ? "Selected vehicle " : "Vehicle ")
                                                    + displayName + ", " + vehicleId
                                                    + (retired ? ", retired" : maintenance ? ", maintenance" : available ? ", available" : ", rented")
                                                    + ", daily rate R " + dailyRateText
                                    background: FocusFrame {
                                        hovered: vehicleRow.hovered
                                        objectName: "fleetTableFocus"
                                        cobaltStyle: true
                                        cornerRadius: 6
                                        keyboardFocused: tableView.activeFocus &&
                                                         tableView.currentIndex === vehicleRow.index
                                        selected: fleet.selectedId === vehicleRow.vehicleId
                                    }
                                    contentItem: RowLayout {
                                        spacing: 10
                                        Label {
                                            text: vehicleRow.displayName
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 65
                                            color: designTokens.cobaltInk
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: vehicleRow.vehicleId
                                            Layout.preferredWidth: 70
                                            color: designTokens.cobaltMuted
                                            font.pixelSize: 12
                                        }
                                        Label {
                                            text: vehicleRow.vehicleType
                                            visible: tableView.width > 560
                                            Layout.preferredWidth: 76
                                            color: designTokens.cobaltMuted
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            objectName: "fleetTableRate"
                                            text: window.exactMoney(vehicleRow.dailyRateText)
                                            Layout.preferredWidth: 110
                                            color: designTokens.cobaltInk
                                            font.pixelSize: 12
                                        }
                                        FleetStatusPill {
                                            objectName: "fleetTableStatusPill"
                                            available: vehicleRow.available
                                            retired: vehicleRow.retired
                                             maintenance: vehicleRow.maintenance
                                            Layout.preferredWidth: 80
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        id: vehicleInspectorPanel
                        objectName: "vehicleInspector"
                        // Owner-directed catalogue-first layout, preserve the tested minimum inspector width.
                        Layout.preferredWidth: Math.max(320,
                            (fleetWorkspaceRow.width - fleetWorkspaceRow.spacing) * 0.28)
                        Layout.minimumWidth: 320
                        Layout.maximumWidth: Layout.preferredWidth
                        Layout.fillHeight: true
                        color: designTokens.surface
                        border.color: designTokens.cobaltBorder
                        radius: 8
                        Flickable {
                            id: fleetInspectorScroll
                            objectName: "fleetInspectorScroll"
                            anchors.fill: parent
                            clip: true
                            readonly property int inset: 14
                            readonly property bool scrollEnabled: true
                            contentWidth: width
                            contentHeight: scrollEnabled ? Math.max(height, fleetInspectorContent.implicitHeight + 2 * inset) : height
                            boundsBehavior: Flickable.StopAtBounds
                            interactive: scrollEnabled
                            ScrollBar.vertical: ScrollBar { policy: fleetInspectorScroll.scrollEnabled ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
                            onContentHeightChanged: contentY = Math.min(contentY, Math.max(0, contentHeight - height))
                            Connections {
                                target: window
                                function onActiveFocusItemChanged() {
                                    if (!fleetInspectorScroll.scrollEnabled || window.workspace !== 1)
                                        return
                                    const focused = window.activeFocusItem
                                    let ancestor = focused
                                    while (ancestor && ancestor !== fleetInspectorContent)
                                        ancestor = ancestor.parent
                                    if (!focused || !ancestor)
                                        return
                                    const top = focused.mapToItem(fleetInspectorScroll.contentItem, 0, 0).y
                                    const bottom = top + focused.height
                                    if (top < fleetInspectorScroll.contentY)
                                        fleetInspectorScroll.contentY = Math.max(0, top - 8)
                                    else if (bottom > fleetInspectorScroll.contentY + fleetInspectorScroll.height)
                                        fleetInspectorScroll.contentY = Math.min(fleetInspectorScroll.contentHeight - fleetInspectorScroll.height,
                                            bottom - fleetInspectorScroll.height + 8)
                                }
                            }
                            ColumnLayout {
                            id: fleetInspectorContent
                            x: fleetInspectorScroll.inset
                            y: fleetInspectorScroll.inset
                            width: fleetInspectorScroll.width - 2 * fleetInspectorScroll.inset
                            height: implicitHeight
                            // Keep the owner's wide hero and larger price while
                            // fitting the genuine history-removal notice inside
                            // the inspector instead of clipping it at 860px.
                            spacing: window.height < 800 ? 5 : 7
                            RowLayout {
                                Label {
                                    text: fleet.selectedId === "" ? "VEHICLE INSPECTOR" : "SELECTED VEHICLE"
                                    color: designTokens.cobaltAccent
                                    font.pixelSize: 11
                                    font.letterSpacing: 1.1
                                    font.weight: Font.DemiBold
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                                Button {
                                    id: fleetInspectorCloseButton
                                    objectName: "fleetInspectorCloseButton"
                                    text: ""
                                    visible: fleet.selectedId !== ""
                                    Layout.preferredWidth: 36
                                    Layout.maximumWidth: 36
                                    Layout.preferredHeight: 36
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    Accessible.name: "Close selected vehicle details"
                                    Accessible.description: "Clear the Fleet selection without changing any vehicle record"
                                    background: Rectangle {
                                        radius: 9
                                        color: fleetInspectorCloseButton.hovered
                                            ? "#34445B" : "#232B36"
                                        border.width: fleetInspectorCloseButton.activeFocus
                                            ? designTokens.focusWidth : 1
                                        border.color: fleetInspectorCloseButton.activeFocus
                                            ? "#A9C8FF" : "#66758A"
                                    }
                                    contentItem: Item {
                                        R2LucideIcon {
                                            objectName: "fleetInspectorCloseIcon"
                                            anchors.centerIn: parent
                                            iconName: "x"
                                            tone: "inverse"
                                            width: 18
                                            height: 18
                                        }
                                    }
                                    onClicked: fleet.clearSelection()
                                }
                            }
                            Rectangle {
                                objectName: "fleetInspectorEmptyArt"
                                visible: fleet.selectedId === ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: 112
                                color: designTokens.cobaltMatte
                                radius: 6
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 13
                                    spacing: 4
                                    Label {
                                        text: "RENTAL WORKFLOW"
                                        color: designTokens.shellMuted
                                        font.pixelSize: 10
                                        font.letterSpacing: 1.0
                                        font.weight: Font.DemiBold
                                    }
                                    Label {
                                        text: "Choose with confidence"
                                        color: "#FFFFFF"
                                        font.pixelSize: window.height < 800 ? 19 : 21
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                    }
                                    Label {
                                        text: "Compare rates and availability before booking."
                                        color: "#C3CAD5"
                                        font.pixelSize: 12
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }
                            Rectangle {
                                id: fleetInspectorHero
                                objectName: "fleetInspectorSelectedArt"
                                visible: fleet.selectedId !== ""
                                Layout.fillWidth: true
                                // Keep the full caption above the media at both window sizes.
                                // Preserve the previous photo-region height rather than shrinking it.
                                readonly property real captionHeight: Math.ceil(
                                    fleetSelectedHeroCaption.y + fleetSelectedHeroCaption.implicitHeight + 8)
                                Layout.preferredHeight: captionHeight + (window.height < 800 ? 123 : 149)
                                Layout.minimumHeight: captionHeight + (window.height < 800 ? 123 : 141)
                                color: designTokens.cobaltMatte
                                radius: 10
                                clip: true
                                Accessible.role: Accessible.Grouping
                                Accessible.name: "Selected " + fleet.selectedName +
                                                 ", " + fleet.selectedId + ", " +
                                                 (fleet.selectedRetired ? "retired" : fleet.selectedMaintenance ? "maintenance" : fleet.selectedAvailable ? "available" : "rented")
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.topMargin: fleetInspectorHero.captionHeight
                                    objectName: "fleetInspectorMediaStage"
                                    color: inspectorPhoto.visible ? "#E6EAF0" : designTokens.canvas
                                    radius: 10
                                    z: 0
                                }
                                Column {
                                    id: fleetSelectedHeroCaption
                                    objectName: "fleetSelectedHeroCaption"
                                    x: 14
                                    y: 8
                                    width: parent.width - 28
                                    height: implicitHeight
                                    spacing: 2
                                    z: 4
                                    Label {
                                        objectName: "fleetSelectedHeroName"
                                        width: parent.width
                                        text: fleet.selectedName
                                        color: "#FFFFFF"
                                        font.pixelSize: window.height < 800 ? 18 : 22
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        objectName: "fleetSelectedHeroIdentity"
                                        width: parent.width
                                        text: fleet.selectedId + " · " + fleet.selectedType +
                                              " · " + (fleet.selectedRetired ? "Retired" : fleet.selectedMaintenance ? "Maintenance" : fleet.selectedAvailable ? "Available" : "Rented")
                                        color: designTokens.shellMuted
                                        font.pixelSize: window.height < 800 ? 11 : 12
                                        elide: Text.ElideRight
                                    }
                                }
                                Image {
                                    id: inspectorPhoto
                                    objectName: "fleetInspectorPhoto"
                                    anchors.fill: parent
                                    anchors.topMargin: fleetInspectorHero.captionHeight
                                    // Resolve availability, credit and restore state together.
                                    readonly property var photoDetails:
                                        fleetPhotos.revision >= 0 && fleet.selectedId !== ""
                                            ? fleetPhotos.photoDetails(fleet.selectedId) : ({})
                                    readonly property bool photoAvailable: photoDetails.available === true

                                    source: photoAvailable

                                        ? "image://fleetphotos/" + fleet.selectedId

                                          + "?v=" + fleetPhotos.revision : ""

                                    // Failed or loading image cannot conceal the fallback silhouette.

                                    visible: photoAvailable && status === Image.Ready
                                    // The original uncropped photo is still available
                                    // via View full; its recorded credit is retained.
                                    // Bound the compact preview texture, not the full-photo viewer.
                                    // Fixed dimensions avoid new requests during layout changes.
                                    sourceSize: Qt.size(640, 480)
                                    fillMode: Image.PreserveAspectFit
                                    cache: false
                                    Accessible.name: "Illustrative model photo for " + fleet.selectedName
                                    Accessible.description: "Reference picture only, not the actual rental vehicle"
                                }
                                VehicleSilhouette {
                                    objectName: "fleetInspectorFallbackArt"
                                    anchors.centerIn: inspectorPhoto
                                    anchors.verticalCenterOffset:
                                        fleet.selectedType === "Motorcycle" ? -10 : 0
                                    visible: !inspectorPhoto.visible
                                    vehicleType: fleet.selectedType
                                }
                                Label {
                                    objectName: "fleetInspectorFallbackModelLabel"
                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottomMargin: 4
                                    visible: !inspectorPhoto.visible &&
                                        fleet.selectedType === "Motorcycle" &&
                                        fleet.selectedId !== ""
                                    // Bind to the selected C++ model, not a stale ID->name map.
                                    text: fleet.selectedName
                                    width: Math.min(implicitWidth, parent.width - 16)
                                    elide: Text.ElideRight
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: designTokens.cobaltInk
                                    padding: 3
                                    z: 1
                                    Accessible.name: "Generic motorcycle illustration for " + text
                                    Accessible.description:
                                        "The label identifies the vehicle model; this illustration is not model-specific"
                                    background: Rectangle {
                                        color: "#F3FFFFFF"
                                        radius: 5
                                    }
                                }
                                // A compact top-left marker never overflows into the
                                // vehicle heading or fights the photo action.
                                Label {
                                    objectName: "fleetPhotoDisclaimer"
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: 6
                                    anchors.topMargin: fleetInspectorHero.captionHeight + 7
                                    font.pixelSize: 10
                                    text: inspectorPhoto.visible ? "Reference image" :
                                          inspectorPhoto.status === Image.Loading ? "Loading image" :
                                          inspectorPhoto.photoAvailable && inspectorPhoto.status === Image.Error ? "Image unavailable" : "Illustration"
                                    color: designTokens.shellText
                                    visible: fleet.selectedId !== ""
                                    Accessible.name: text
                                    Accessible.description: inspectorPhoto.visible
                                        ? "Reference picture only, not the actual rental vehicle"
                                        : "Generic vehicle artwork; no photograph is displayed"
                                    background: Rectangle {
                                        color: designTokens.shell
                                        radius: 4
                                    }
                                }
                                // Optional full-size, uncropped inspection of
                                // already decoded media. Does not modify source
                                // images or imply this is the stock unit.
                                StudioPhotoButton {
                                    id: fleetViewFullPhotoButton
                                    objectName: "fleetViewFullPhotoButton"
                                    text: "View full"
                                    // The restore control occupies bottom-right
                                    // when a disposable custom photo is present.
                                    // Keep both read-only/photo actions reachable.
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 6
                                    height: window.height < 800 ? 27 : 30
                                    z: 2
                                    visible: inspectorPhoto.visible
                                    activeFocusOnTab: true
                                    Accessible.name: "View uncropped illustrative photo for " +
                                                     fleet.selectedName
                                    onClicked: window.openFullFleetPhoto()
                                }
                                // Overlay, not an extra layout row. Preserve
                                // the Book action's room at compact desktop sizes.
                                StudioPhotoButton {
                                    id: fleetReplacePhotoButton
                                    objectName: "fleetReplacePhotoButton"
                                    text: window.height < 800 ? "Change" : "Change photo"
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 6
                                    anchors.topMargin: fleetInspectorHero.captionHeight + 7
                                    z: 2
                                    visible: (!persistentFictionalDemo || primarySqliteWorkspace)
                                    activeFocusOnTab: true
                                    height: window.height < 800 ? 27 : 32
                                    Accessible.name: "Choose a local photo for the selected vehicle"
                                    onClicked: {
                                        window.photoChangeTargetId = fleet.selectedId
                                        window.photoChangeNotice = ""
                                        selectedFleetPhotoDialog.open()
                                    }
                                }
                                StudioPhotoButton {
                                    id: fleetRestoreDefaultPhotoButton
                                    objectName: "fleetRestoreDefaultPhotoButton"
                                    text: window.height < 800 ? "Reset" : "Restore default"
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.margins: 6
                                    z: 2
                                    height: window.height < 800 ? 27 : 32
                                    visible: (!persistentFictionalDemo || primarySqliteWorkspace) && fleet.selectedId !== "" &&
                                             inspectorPhoto.photoDetails.custom === true
                                    activeFocusOnTab: true
                                    Accessible.name: "Restore the original vehicle image"
                                    onClicked: {
                                        window.photoResetTargetId = fleet.selectedId
                                        window.photoChangeNotice = ""
                                        fleetRestorePhotoDialog.open()
                                    }
                                }
                            }
                            // Exact image attribution belongs to white factual
                            // details, separate from the selected photograph.
                            Label {
                                objectName: "fleetInspectorPhotoCredit"
                                visible: fleet.selectedId !== "" && inspectorPhoto.visible
                                readonly property var record: inspectorPhoto.photoDetails.credit || ({})
                                text: record.kind === "custom"
                                    ? "CUSTOM PHOTO · Source unverified"
                                    : record.creator
                                      ? "PHOTO CREDIT · " + record.creator + " · " + record.licence
                                      : "PHOTO CREDIT · Source details unavailable"
                                color: designTokens.cobaltMuted
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                Accessible.name: text
                                Accessible.description: "Exact source-backed image credit. " + text
                            }
                            // Selection context is in the dark photographic header.
                            // The neutral empty selection remains explicit and honest.
                            Label {
                                visible: fleet.selectedId === ""
                                text: "Select a vehicle"
                                color: designTokens.cobaltInk
                                font.pixelSize: window.height < 800 ? 23 : 28
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Label {
                                objectName: "fleetInspectorEmptyDescription"
                                // The wide editorial summary already explains
                                // the selection action. Keep this help for the
                                // compact inspector where the guide is hidden.
                                visible: fleet.selectedId === "" && window.height < 800
                                text: "Choose a Gallery card or Table row to see verified vehicle details."
                                color: designTokens.cobaltMuted
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                            // Honest, source-backed wide Fleet empty state.
                            // Never preselect an item or fabricate specifications.
                            Rectangle {
                                objectName: "fleetInspectorEmptyGuide"
                                visible: fleet.snapshotAvailable && fleet.selectedId === "" && window.height >= 800
                                Layout.fillWidth: true
                                Layout.preferredHeight: 120
                                radius: 8
                                color: "#F1F4F8"
                                border.color: designTokens.cobaltBorder
                                border.width: 1
                                Accessible.role: Accessible.Grouping
                                Accessible.name: "Fleet summary, " +
                                    fleet.totalCount + " vehicles, " +
                                    fleet.availableCount + " available"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 5
                                    Label {
                                        text: "FLEET SUMMARY"
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 0.6
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Label {
                                                objectName: "fleetInspectorEmptyTotal"
                                                text: String(fleet.totalCount)
                                                color: designTokens.cobaltInk
                                                font.pixelSize: 22
                                                font.weight: Font.DemiBold
                                            }
                                            Label {
                                                text: "Vehicles in fleet"
                                                color: designTokens.cobaltMuted
                                                font.pixelSize: 11
                                            }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: designTokens.cobaltBorder
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Label {
                                                objectName: "fleetInspectorEmptyAvailable"
                                                text: String(fleet.availableCount)
                                                color: designTokens.cobaltSuccess
                                                font.pixelSize: 22
                                                font.weight: Font.DemiBold
                                            }
                                            Label {
                                                text: "Available to rent"
                                                color: designTokens.cobaltMuted
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                    Rectangle {
                                        id: fleetAvailableTrack
                                        objectName: "fleetAvailableTrack"
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 6
                                        radius: 3
                                        color: designTokens.cobaltBorder
                                        visible: fleet.totalCount > 0
                                        Accessible.role: Accessible.Indicator
                                        Accessible.name: fleet.availableCount + " of " + fleet.totalCount + " vehicles available"
                                        Rectangle {
                                            objectName: "fleetAvailableFill"
                                            height: parent.height
                                            width: parent.width * (fleet.totalCount > 0 ? Math.max(0, Math.min(1, fleet.availableCount / fleet.totalCount)) : 0)
                                            radius: parent.radius
                                            color: designTokens.cobaltSuccess
                                        }
                                    }
                                    Label {
                                        objectName: "fleetSummaryInstruction"
                                        text: "Select to view rental details."
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 11
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                            Label {
                                objectName: "fleetInspectorDetailsHeading"
                                visible: fleet.selectedId !== ""
                                text: "VEHICLE DETAILS"
                                color: designTokens.cobaltMuted
                                font.pixelSize: window.height < 800 ? 11 : 12
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.6
                                Layout.fillWidth: true
                            }
                            // Actual selected C++ identity, never invented specs.
                            RowLayout {
                                objectName: "fleetInspectorIdentityFacts"
                                visible: fleet.selectedId !== "" && window.height >= 800
                                Layout.fillWidth: true
                                spacing: 8
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Label { text: "VEHICLE ID"; color: designTokens.secondaryText; font.pixelSize: 10 }
                                    Label {
                                        objectName: "fleetInspectorIdentityId"
                                        text: fleet.selectedId
                                        color: designTokens.cobaltInk; font.pixelSize: 13; font.weight: Font.DemiBold
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Label { text: "CATEGORY"; color: designTokens.secondaryText; font.pixelSize: 10 }
                                    Label {
                                        objectName: "fleetInspectorIdentityType"
                                        text: fleet.selectedType
                                        color: designTokens.cobaltInk; font.pixelSize: 13; font.weight: Font.DemiBold
                                    }
                                }
                            }
                            Rectangle { Layout.fillWidth: true; height: 1; color: designTokens.cobaltBorder }
                            Label {
                                text: fleet.selectedId === "" ? "" : fleet.selectedDetails
                                color: designTokens.cobaltMuted; wrapMode: Text.WordWrap
                            }
                            Rectangle {
                                objectName: "fleetInspectorRateBand"
                                visible: fleet.selectedId !== ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: window.height < 800 ? 60 : 72
                                radius: 8
                                color: "#EDF3FF"
                                border.color: "#C6D5ED"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 11
                                    spacing: 7
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Label {
                                            text: "DAILY RENTAL RATE"
                                            color: designTokens.cobaltMuted
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            objectName: "fleetInspectorRateValue"
                                            text: window.exactMoney(fleet.selectedRate)
                                            color: designTokens.cobaltInk
                                            font.pixelSize: window.height < 800 ? 23 : 30
                                            font.weight: Font.DemiBold
                                            // Keep the established spoken rate stable,
                                            // independent of visual digit grouping.
                                            Accessible.name: "Daily rental rate R " +
                                                fleet.selectedRate +
                                                ". No payment has been collected."
                                        }
                                    }
                                    FleetStatusPill {
                                        objectName: "fleetInspectorStatusPill"
                                        available: fleet.selectedAvailable
                                        retired: fleet.selectedRetired
                                         maintenance: fleet.selectedMaintenance
                                    }
                                }
                            }
                            // Avoid distributing surplus height above actions:
                            // in the wide layout it pushed the final lifecycle
                            // explanation outside the white inspector boundary.
                            Item { Layout.preferredHeight: window.height < 800 ? 0 : 4 }
                            Label {
                                objectName: "inspectorHint"
                                // Avoid repeating the empty-state guidance
                                // beneath the factual wide summary.
                                visible: fleet.selectedId !== "" || window.height < 800
                                text: fleet.selectedId === ""
                                      ? "Select a vehicle to inspect its details and availability."
                                      : fleet.selectedRetired ? "Retired. Reactivate before booking." : fleet.selectedMaintenance ? "Scheduled maintenance. Review operations before booking." : fleet.selectedAvailable
                                        ? "Available to book."
                                        : "Already rented. Return the active rental before booking this vehicle again."
                                color: designTokens.cobaltMuted; Layout.fillWidth: true; wrapMode: Text.WordWrap
                                font.pixelSize: window.height < 800 ? 12 : 13
                            }
                            ColumnLayout {
                                id: fleetInlineBookingSlot
                                Layout.fillWidth: true
                                visible: !fleetWorkspacePage.dockedBooking
                                spacing: 0
                                // Reparent the same control, not a second booking command.
                            Button {
                                id: bookSelectedFleetButton
                                objectName: "fleetBookSelectedButton"
                                parent: fleetWorkspacePage.dockedBooking ? fleetBookingDockRow : fleetInlineBookingSlot
                                Layout.fillWidth: !fleetWorkspacePage.dockedBooking
                                Layout.preferredWidth: fleetWorkspacePage.dockedBooking ? 230 : -1
                                Layout.minimumHeight: 44
                                text: "Book selected vehicle"
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: !bookSelectedFleetButton.enabled ? "#E0E3E9" :
                                           bookSelectedFleetButton.down ? designTokens.cobaltPressed :
                                           bookSelectedFleetButton.hovered ? designTokens.cobaltHover : designTokens.cobaltAccent
                                    border.width: bookSelectedFleetButton.activeFocus ? 3 : 0
                                    border.color: designTokens.cobaltInk
                                }
                                contentItem: Text {
                                    text: bookSelectedFleetButton.text
                                    font.bold: true
                                    color: bookSelectedFleetButton.enabled ? "#FFFFFF" : designTokens.cobaltMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                enabled: fleet.selectedId !== "" && fleet.selectedAvailable
                                activeFocusOnTab: true
                                Accessible.name: "Create rental for selected available vehicle"
                                Accessible.description: fleet.selectedId === ""
                                    ? "Select an available Fleet vehicle first"
                                    : fleet.selectedAvailable
                                      ? "Opens the guided rental quote for " + fleet.selectedId
                                      : fleet.selectedRetired ? "This vehicle is retired" : fleet.selectedMaintenance ? "This vehicle is in maintenance" : "This vehicle is currently rented"
                                onClicked: window.bookSelectedFleetVehicle()
                            }
                            }
                            Button {
                                id: fleetEditButton
                                objectName: "fleetEditButton"
                                visible: primarySqliteWorkspace && fleet.selectedId !== ""
                                enabled: fleet.snapshotAvailable && (fleet.selectedAvailable || fleet.selectedRetired)
                                Layout.fillWidth: true
                                Layout.minimumHeight: 44
                                text: "Edit vehicle"
                                Accessible.name: text
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: fleetEditButton.hovered && fleetEditButton.enabled ? "#E4ECFA" : "#F1F4F8"
                                    border.color: fleetEditButton.activeFocus ? designTokens.cobaltInk : designTokens.inputBorder
                                    border.width: fleetEditButton.activeFocus ? 3 : 1
                                }
                                contentItem: Text {
                                    text: fleetEditButton.text
                                    color: fleetEditButton.enabled ? designTokens.cobaltInk : designTokens.cobaltMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: {
                                    const review = fleet.beginEdit(fleet.selectedId)
                                    if (review.id) {
                                        fleetEditDialog.review = review
                                        fleetEditDialog.open()
                                    }
                                }
                            }
                            DomainMessage {
                                color: designTokens.cobaltInk
                                visible: primarySqliteWorkspace && fleet.editMessage !== ""
                                text: fleet.editMessage
                            }
                            DangerButton {
                                id: removeSelectedFleetButton
                                objectName: "fleetRemoveSelectedButton"
                                Layout.fillWidth: true
                                Layout.minimumHeight: 44
                                text: "Remove selected vehicle"
                                activeFocusOnTab: true
                                enabled: fleet.selectedId !== "" &&
                                         fleet.selectedAvailable &&
                                         fleetRemove.canRemoveVehicle(fleet.selectedId)
                                Accessible.name: "Remove selected available vehicle"
                                Accessible.description: !fleetRemove.canRemove
                                    ? "Removal is unavailable in this saved session"
                                    : fleet.selectedRetired ? "Reactivate this vehicle before removal"
                                    : !fleet.selectedAvailable
                                      ? "Return the active rental before vehicle removal"
                                      : fleetRemove.hasRentalHistory(fleet.selectedId)
                                        ? "Historical rental records reference this vehicle. Removal is blocked."
                                        : "Requires exact vehicle ID confirmation"
                                onClicked: {
                                    fleetRemove.clearMessage()
                                    fleetRemoveDialog.targetId = fleet.selectedId
                                    fleetRemoveDialog.targetName = fleet.selectedName
                                    fleetRemoveDialog.open()
                                }
                            }
                            Label {
                                objectName: "fleetRentalHistoryHint"
                                visible: fleet.selectedId !== "" &&
                                         fleet.selectedAvailable &&
                                         fleetRemove.hasRentalHistory(fleet.selectedId)
                                text: "Removal blocked: rental history still references this vehicle."
                                color: designTokens.cobaltMuted
                                wrapMode: Text.WordWrap
                                font.pixelSize: 12
                                Layout.fillWidth: true
                                Accessible.name: text
                            }
                            DomainMessage {
                                objectName: "fleetRemoveMessage"
                                color: designTokens.cobaltInk
                                text: fleetRemove.lastMessage
                            }
                            }
                        }
                    }
                    FleetAddDialog {
                        id: fleetAddDialog
                        objectName: "fleetAddDialog"
                        anchors.centerIn: parent
                        command: fleetAdmin
                        focusReturn: fleetAddButton
                    }
                    Dialog {
                        id: fleetEditDialog
                        objectName: "fleetEditDialog"
                        anchors.centerIn: parent
                        modal: true
                        focus: true
                        title: "Edit vehicle"
                        width: Math.min(560, parent ? parent.width - 64 : 520)
                        property var review: ({})
                        property bool confirmLifecycle: false
                        onOpened: {
                            confirmLifecycle = false
                            editBrand.text = review.brand
                            editModel.text = review.model
                            editRate.text = review.rate
                            editSpec.value = review.spec
                            editBrand.forceActiveFocus(Qt.TabFocusReason)
                        }
                        onClosed: {
                            fleet.cancelEdit()
                            Qt.callLater(function() {
                                if(fleetEditButton.visible && fleetEditButton.enabled)
                                    fleetEditButton.forceActiveFocus(Qt.TabFocusReason)
                                else fleetAddButton.forceActiveFocus(Qt.TabFocusReason)
                            })
                        }
                        contentItem: ColumnLayout {
                            spacing: 9
                            Label {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: (fleetEditDialog.review.id || "") + " · " +
                                      (fleetEditDialog.review.kind || "") + " · " +
                                      (fleetEditDialog.review.retired ? "Retired" : "Available")
                                font.weight: Font.DemiBold
                                color: designTokens.cobaltInk
                            }
                            Label {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: "Changes apply to future rentals. Existing booked amounts and vehicle ID are retained."
                                color: designTokens.cobaltMuted
                            }
                            AccessibleTextField { id: editBrand; objectName: "fleetEditBrand"; fieldPurpose: "Vehicle brand"; Layout.fillWidth: true }
                            AccessibleTextField { id: editModel; objectName: "fleetEditModel"; fieldPurpose: "Vehicle model"; Layout.fillWidth: true }
                            AccessibleTextField { id: editRate; objectName: "fleetEditRate"; fieldPurpose: "Daily rental rate in rand"; Layout.fillWidth: true }
                            RowLayout {
                                Label { text: fleetEditDialog.review.kind === "Motorcycle" ? "Engine capacity (cc)" : "Doors" }
                                SpinBox {
                                    id: editSpec
                                    objectName: "fleetEditSpec"
                                    from: fleetEditDialog.review.kind === "Motorcycle" ? 50 : 2
                                    to: fleetEditDialog.review.kind === "Motorcycle" ? 3000 : 8
                                    editable: true
                                    Accessible.name: "Vehicle specification"
                                }
                            }
                            DomainMessage { Layout.fillWidth: true; text: fleet.editMessage }
                            RowLayout {
                                Layout.fillWidth: true
                                Button { text: "Cancel"; onClicked: fleetEditDialog.close() }
                                Item { Layout.fillWidth: true }
                                Button {
                                    objectName: "fleetEditSave"
                                    text: "Save changes"
                                    enabled: fleet.snapshotAvailable && !fleetEditDialog.confirmLifecycle
                                    onClicked: {
                                        if(fleet.saveEdit(editBrand.text, editModel.text, editRate.text, editSpec.value))
                                            fleetEditDialog.close()
                                    }
                                }
                            }
                            Rectangle { Layout.fillWidth: true; height: 1; color: designTokens.cobaltBorder }
                            Label {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: fleetEditDialog.confirmLifecycle
                                    ? "Confirm status change? Unsaved edits will not be applied."
                                    : "Retirement preserves history and prevents new bookings."
                                color: designTokens.cobaltMuted
                            }
                            Button {
                                objectName: "fleetLifecycleAction"
                                Layout.fillWidth: true
                                enabled: fleet.snapshotAvailable
                                text: (fleetEditDialog.confirmLifecycle ? "Confirm " : "") +
                                    (fleetEditDialog.review.retired ? "reactivation" : "retirement")
                                onClicked: {
                                    if(!fleetEditDialog.confirmLifecycle) {
                                        fleetEditDialog.confirmLifecycle = true
                                        return
                                    }
                                    if(fleet.applyRetirement(!fleetEditDialog.review.retired))
                                        fleetEditDialog.close()
                                }
                            }
                        }
                    }
                    FleetRemoveDialog {
                        id: fleetRemoveDialog
                        objectName: "fleetRemoveDialog"
                        anchors.centerIn: parent
                        command: fleetRemove
                        fleetController: fleet
                        focusReturn: removeSelectedFleetButton
                        fallbackFocusReturn: fleetAddButton
                    }
                }
                Rectangle {
                    id: fleetBookingDock
                    objectName: "grandTourFleetBookingDock"
                    visible: fleetWorkspacePage.dockedBooking
                    Layout.fillWidth: true
                    Layout.preferredHeight: 58
                    radius: 8
                    color: designTokens.surface
                    border.color: designTokens.cobaltBorder
                    Accessible.role: Accessible.Grouping
                    Accessible.name: "Selected vehicle booking"
                    RowLayout {
                        id: fleetBookingDockRow
                        anchors.fill: parent
                        anchors.margins: 7
                        spacing: 16
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 1
                            Label {
                                objectName: "grandTourDockIdentity"
                                Layout.fillWidth: true
                                text: fleet.selectedId === "" ? "Choose a vehicle" :
                                    fleet.selectedName + "  ·  " + fleet.selectedId
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: designTokens.cobaltInk
                                elide: Text.ElideRight
                            }
                            Label {
                                Layout.fillWidth: true
                                text: fleet.selectedId === "" ? "Select a vehicle to review its daily rate and availability." :
                                    fleet.selectedRetired ? "Retired. Reactivate before booking." :
                                    fleet.selectedMaintenance ? "Scheduled maintenance. Booking unavailable." :
                                    fleet.selectedAvailable ? "Available to book." : "Already rented. Booking unavailable."
                                color: designTokens.cobaltMuted
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        Label {
                            objectName: "grandTourDockRate"
                            visible: fleet.selectedId !== ""
                            text: fleet.selectedId === "" ? "" : window.exactMoney(fleet.selectedRate) + " / day"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            color: designTokens.cobaltInk
                        }
                        FleetStatusPill {
                            visible: fleet.selectedId !== ""
                            available: fleet.selectedAvailable
                            retired: fleet.selectedRetired
                            maintenance: fleet.selectedMaintenance
                        }
                    }
                }
                }

                // UX-S1: page-level scroll keeps lower rental controls reachable.
                Flickable {
                    id: rentalsPageScroll
                    objectName: "rentalsPageScroll"
                    readonly property bool narrowRentals: rentalPageContent.width < 900
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: rentalPageContent.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {
                        objectName: "rentalsPageScrollBar"
                        policy: ScrollBar.AlwaysOn
                    }
                    // In the stacked layout, ordinary Tab focus and modal
                    // focus restoration must reveal offscreen controls too.
                    // Restrict this to descendants of the page, not sidebar
                    // navigation or modal overlay items.
                    function revealFocusedControl() {
                        if (!narrowRentals || window.workspace !== 2 || !visible)
                            return
                        const focused = window.activeFocusItem
                        let ancestor = focused
                        while (ancestor && ancestor !== rentalPageContent)
                            ancestor = ancestor.parent
                        if (!focused || !ancestor || !focused.visible || !focused.enabled)
                            return
                        window.revealRentalFocus(focused)
                    }
                    Connections {
                        target: window
                        function onActiveFocusItemChanged() {
                            rentalsPageScroll.revealFocusedControl()
                            // Recheck after Qt settles layouts and focus scopes.
                            Qt.callLater(rentalsPageScroll.revealFocusedControl)
                        }
                    }
                    onNarrowRentalsChanged: {
                        if (narrowRentals)
                            Qt.callLater(revealFocusedControl)
                    }
                    ColumnLayout {
                        id: rentalPageContent
                        width: Math.max(0, rentalsPageScroll.width - 18)
                        spacing: window.height < 800 ? 8 : 10
                    // Keep a quiet persistence notice and the source-backed booking
                    // feedback; the create command now belongs to the register header.
                    RowLayout {
                        objectName: "rentalActionToolbar"
                        Layout.fillWidth: true
                        Layout.minimumHeight: 22
                        spacing: 10
                        Label {
                            objectName: "rentalFictionalDisclosure"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            // Header and sidebar already disclose retention
                            // mode. Give an independent, useful money qualifier
                            // rather than repeating the same reset notice.
                            text: "Booked values describe contracts, not payments"
                            color: designTokens.secondaryText
                            font.pixelSize: window.height < 800 ? 11 : 12
                            elide: Text.ElideRight
                            Accessible.name: text
                        }
                        
                        DomainMessage {
                            objectName: "rentalBookingMessage"
                            Layout.fillWidth: false
                            Layout.preferredWidth: text === "" ? 0 : Math.min(230, implicitWidth)
                            Layout.maximumWidth: 230
                            emphasized: window.returnOutcomeNotice !== ""
                                        ? window.returnOutcomeSucceeded
                                        : window.bookingReceiptNotice !== ""
                            text: window.returnOutcomeNotice !== ""
                                  ? window.returnOutcomeNotice
                                  : window.bookingReceiptNotice !== ""
                                    ? window.bookingReceiptNotice
                                    : window.bookingCancelledNotice !== ""
                                      ? window.bookingCancelledNotice
                                      : bookingActions.lastMessage
                        }
                    }
                    ColumnLayout {
                        objectName: "rentalOperationsToolbar"
                        visible: reservationActions.supported || reportActions.supported || operationsActions.supported
                        Layout.fillWidth: true
                        spacing: 6
                        Label {
                            text: "OPERATIONS  /  WORKSPACE TOOLS"
                            color: designTokens.cobaltMuted
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.1
                        }
                        GridLayout {
                            objectName: "rentalOperationsCommandGrid"
                            Layout.fillWidth: true
                            columns: rentalsPageScroll.narrowRentals ? 2 : 3
                            columnSpacing: 8
                            rowSpacing: 6
                            Button {
                                id: reservationOpen
                                objectName: "reservationOpen"
                                visible: reservationActions.supported
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.minimumHeight: 44
                                text: "Customers & reservations"
                                Accessible.name: "Customers and reservations"
                                activeFocusOnTab: true
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: reservationOpen.down ? designTokens.cobaltSelection :
                                           reservationOpen.hovered ? designTokens.canvas : designTokens.surface
                                    border.color: reservationOpen.activeFocus ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    border.width: reservationOpen.activeFocus ? 3 : 1
                                }
                                contentItem: RowLayout {
                                    spacing: 6
                                    Label {
                                        text: reservationOpen.text
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: designTokens.cobaltInk
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    R2LucideIcon {
                                        iconName: "chevron-right"
                                        tone: "emerald"
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        Accessible.ignored: true
                                    }
                                }
                                onClicked: reservationDialog.open()
                            }
                            Button {
                                id: reportOpen
                                objectName: "reportOpen"
                                visible: reportActions.supported
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.minimumHeight: 44
                                text: "Reports & settings"
                                Accessible.name: "Reports and workspace settings"
                                activeFocusOnTab: true
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: reportOpen.down ? designTokens.cobaltSelection :
                                           reportOpen.hovered ? designTokens.canvas : designTokens.surface
                                    border.color: reportOpen.activeFocus ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    border.width: reportOpen.activeFocus ? 3 : 1
                                }
                                contentItem: RowLayout {
                                    spacing: 6
                                    Label {
                                        text: reportOpen.text
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: designTokens.cobaltInk
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    R2LucideIcon {
                                        iconName: "chevron-right"
                                        tone: "emerald"
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        Accessible.ignored: true
                                    }
                                }
                                onClicked: reportDialog.open()
                            }
                            Button {
                                id: operationsOpen
                                objectName: "operationsOpen"
                                visible: operationsActions.supported
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.minimumHeight: 44
                                text: "Rental operations"
                                Accessible.name: "Extensions, inspections and maintenance"
                                activeFocusOnTab: true
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: operationsOpen.down ? designTokens.cobaltSelection :
                                           operationsOpen.hovered ? designTokens.canvas : designTokens.surface
                                    border.color: operationsOpen.activeFocus ? designTokens.cobaltAccent : designTokens.cobaltBorder
                                    border.width: operationsOpen.activeFocus ? 3 : 1
                                }
                                contentItem: RowLayout {
                                    spacing: 6
                                    Label {
                                        text: operationsOpen.text
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: designTokens.cobaltInk
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    R2LucideIcon {
                                        iconName: "chevron-right"
                                        tone: "emerald"
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        Accessible.ignored: true
                                    }
                                }
                                onClicked: operationsDialog.open()
                            }
                        }
                    }
                    Dialog {
                        id: reservationDialog
                        objectName: "reservationDialog"
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        width: Math.min(760, window.width - 64)
                        height: Math.min(640, window.height - 64)
                        title: "Customers and reservations"
                        modal: true
                        focus: true
                        padding: 14
                        background: Rectangle {
                            color: designTokens.surface
                            border.color: designTokens.cobaltBorder
                            radius: 10
                        }
                        header: StudioOperationHeader {
                            heading: reservationDialog.title
                        }
                        standardButtons: Dialog.NoButton
                        closePolicy: Popup.CloseOnEscape
                        readonly property string selectedId: reservationPicker.currentValue || ""
                        property string pendingAction: ""
                        onSelectedIdChanged: pendingAction = ""
                        readonly property var selectedRow: {
                            const rows = reservationActions.rows
                            for(let i=0;i<rows.length;i++) if(rows[i].id===selectedId) return rows[i]
                            return ({})
                        }
                        onOpened: {
                            reservationFormScroll.contentY = 0
                            reservationActions.refresh()
                            reservationPicker.currentIndex = -1
                            pendingAction = ""
                            reservationVehicle.text = ""
                            reservationStart.text = reservationActions.todayText
                            reservationEnd.text = ""
                            reservationProfile.currentIndex = 0
                            reservationCondition.currentIndex = -1
                            reservationVehicle.forceActiveFocus(Qt.TabFocusReason)
                        }
                        onClosed: {
                            reservationActions.discardReview()
                            Qt.callLater(function(){if(reservationOpen.visible)reservationOpen.forceActiveFocus(Qt.TabFocusReason)})
                        }
                        // Keep cancellation reachable while the form scrolls; advertise overflow.
                        footer: Item {
                            implicitHeight: 52
                            Label {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                color: designTokens.cobaltMuted
                                text: "Scroll for more records and actions"
                                visible: reservationFormScroll.contentHeight > reservationFormScroll.height + 1
                            }
                            StudioOperationButton {
                                objectName: "reservationClose"
                                text: "Close"
                                Accessible.name: "Close reservations"
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                height: 44
                                onClicked: reservationDialog.close()
                            }
                        }
                        contentItem: Flickable {
                            id: reservationFormScroll
                            objectName: "reservationFormScroll"
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            contentWidth: width
                            contentHeight: Math.max(height, reservationFormContent.implicitHeight + 8)
                            ScrollBar.vertical: ScrollBar {
                                policy: reservationFormScroll.contentHeight > reservationFormScroll.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                            }
                            onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
                            Connections {
                                target: window
                                function onActiveFocusItemChanged() {
                                    if (!reservationDialog.visible) return
                                    const focused = window.activeFocusItem
                                    let ancestor = focused
                                    while (ancestor && ancestor !== reservationFormContent)
                                        ancestor = ancestor.parent
                                    if (!focused || !ancestor) return
                                    const top = focused.mapToItem(reservationFormScroll.contentItem, 0, 0).y
                                    const bottom = top + focused.height
                                    if (top < reservationFormScroll.contentY)
                                        reservationFormScroll.contentY = Math.max(0, top - 8)
                                    else if (bottom > reservationFormScroll.contentY + reservationFormScroll.height)
                                        reservationFormScroll.contentY = Math.min(reservationFormScroll.contentHeight - reservationFormScroll.height,
                                            bottom - reservationFormScroll.height + 8)
                                }
                            }
                            ColumnLayout {
                                id: reservationFormContent
                                width: Math.max(0, reservationFormScroll.width - 16)
                                height: implicitHeight
                                spacing: 9
                                Label {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: "Generated fictional profiles only. Dates include the start and exclude the return date. Values are commitments, not payments."
                                    color: designTokens.cobaltMuted
                                }
                                StudioOperationButton {
                                    objectName: "reservationRefresh"
                                    text: "Refresh records"
                                    onClicked: { reservationDialog.pendingAction="";reservationActions.refresh() }
                                }
                                Label { visible: !reservationActions.available; text: "Reservation records unavailable."; color: designTokens.cobaltMuted }
                                StudioOperationCombo {
                                    id: reservationProfile
                                    objectName: "reservationProfile"
                                    Layout.fillWidth: true
                                    model: reservationActions.profiles
                                    textRole: "name"
                                    valueRole: "id"
                                    enabled: reservationActions.available
                                    Accessible.name: "Fictional customer"
                                    onActivated: reservationActions.discardReview()
                                }
                                AccessibleTextField {
                                    cobaltStyle: true
                                    id: reservationVehicle
                                    objectName: "reservationVehicle"
                                    fieldPurpose: "Vehicle ID"
                                    placeholderText: "Vehicle ID, e.g. C003"
                                    Layout.fillWidth: true
                                    onTextEdited: reservationActions.discardReview()
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    AccessibleTextField {
                                    cobaltStyle: true
                                        id: reservationStart
                                        objectName: "reservationStart"
                                        fieldPurpose: "Reservation start date"
                                        placeholderText: "Start YYYY-MM-DD"
                                        Layout.fillWidth: true
                                        onTextEdited: reservationActions.discardReview()
                                    }
                                    AccessibleTextField {
                                    cobaltStyle: true
                                        id: reservationEnd
                                        objectName: "reservationEnd"
                                        fieldPurpose: "Reservation return date"
                                        placeholderText: "Return YYYY-MM-DD"
                                        Layout.fillWidth: true
                                        onTextEdited: reservationActions.discardReview()
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    StudioOperationButton {
                                        objectName: "reservationPreview"
                                        text: "Review reservation"
                                        enabled: reservationActions.available
                                        onClicked: reservationActions.preview(reservationProfile.currentValue || 0,
                                            reservationVehicle.text,reservationStart.text,reservationEnd.text)
                                    }
                                    StudioOperationButton {
                                        objectName: "reservationConfirm"; primaryCommand: true
                                        text: "Save reservation"
                                        enabled: reservationActions.canConfirm
                                        onClicked: reservationActions.confirm()
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: reservationActions.quoteText
                                    wrapMode: Text.WordWrap
                                    color: designTokens.cobaltInk
                                }
                                DomainMessage { Layout.fillWidth: true; text: reservationActions.message }
                                Label { text: "RESERVATION RECORDS"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                StudioOperationCombo {
                                    id: reservationPicker
                                    displayText: currentIndex >= 0 ? currentText : "Select reservation"
                                    objectName: "reservationPicker"
                                    Layout.fillWidth: true
                                    model: reservationActions.rows.map(function(r){
                                        return {id:r.id, label:"#"+r.id+" · "+r.vehicle+" · "+r.start+" · "+r.status}
                                    })
                                    textRole: "label"
                                    valueRole: "id"
                                    Accessible.name: "Select reservation record"
                                    onActivated: reservationDialog.pendingAction=""
                                }
                                Label {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: reservationDialog.selectedRow.id ?
                                        reservationDialog.selectedRow.profile+" · "+reservationDialog.selectedRow.vehicle+
                                        " · "+reservationDialog.selectedRow.start+" to "+reservationDialog.selectedRow.end+
                                        " · R "+reservationDialog.selectedRow.total+" · "+reservationDialog.selectedRow.status+
                                        (reservationDialog.selectedRow.rental ? " · Rental "+reservationDialog.selectedRow.rental : "") :
                                        "Select a reservation to review its details."
                                    color: designTokens.cobaltInk
                                }
                                StudioOperationCombo {
                                    id: reservationCondition
                                    displayText: currentIndex >= 0 ? currentText : "Select checkout condition"
                                    objectName: "reservationInspectionCondition"
                                    visible: operationsActions.supported
                                    Layout.fillWidth: true
                                    model: ["Good","Minor wear","Needs attention"]
                                    currentIndex: -1
                                    Accessible.name: "Checkout condition for reservation conversion"
                                    onActivated: reservationDialog.pendingAction=""
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    StudioOperationButton {
                                        objectName: "reservationCancel"
                                        text: reservationDialog.pendingAction==="cancel"?"Confirm cancellation":"Cancel reservation"
                                        enabled: reservationActions.available && reservationDialog.selectedRow.canCancel===true
                                        onClicked: {
                                            if(reservationDialog.pendingAction!=="cancel"){reservationDialog.pendingAction="cancel";return}
                                            reservationDialog.pendingAction=""
                                            reservationActions.cancel(reservationDialog.selectedId)
                                        }
                                    }
                                    StudioOperationButton {
                                        objectName: "reservationConvert"
                                        text: reservationDialog.pendingAction==="convert"?"Confirm conversion":"Create rental"
                                        enabled: reservationActions.available && reservationDialog.selectedRow.canConvert===true && (!operationsActions.supported || reservationCondition.currentIndex>=0)
                                        onClicked: {
                                            if(reservationDialog.pendingAction!=="convert"){reservationDialog.pendingAction="convert";return}
                                            reservationDialog.pendingAction=""
                                            if(operationsActions.supported)reservationActions.convertInspected(reservationDialog.selectedId,["GOOD","MINOR_WEAR","NEEDS_ATTENTION"][reservationCondition.currentIndex])
                                            else reservationActions.convert(reservationDialog.selectedId)
                                        }
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: "Conversion is permitted on the scheduled start date only, if the vehicle is actually available."
                                    color: designTokens.cobaltMuted
                                }
                            }
                        }
                    }
                    Dialog {
                        id: reportDialog
                        objectName: "reportDialog"
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        width: Math.min(800,window.width-64)
                        height: Math.min(600,window.height-64)
                        title: "Operations reports"
                        modal: true
                        focus: true
                        padding: 14
                        background: Rectangle {
                            color: designTokens.surface
                            border.color: designTokens.cobaltBorder
                            radius: 10
                        }
                        header: StudioOperationHeader {
                            heading: reportDialog.title
                        }
                        standardButtons: Dialog.NoButton
                        closePolicy: Popup.CloseOnEscape
                        onOpened: {
                            reportKind.currentIndex = reportKind.model.indexOf(reportActions.kind)
                            reportStatus.currentIndex = reportActions.statuses(reportKind.currentText).indexOf(reportActions.status)
                            reportFrom.clear()
                            reportTo.clear()
                            reportFleetView.currentIndex = window.gallery ? 0 : 1
                            reportActions.refresh(reportKind.currentText,reportStatus.currentText,reportFrom.text,reportTo.text)
                            reportKind.forceActiveFocus(Qt.TabFocusReason)
                        }
                        onClosed: {
                            reportActions.invalidate()
                            Qt.callLater(function(){if(reportOpen.visible)reportOpen.forceActiveFocus(Qt.TabFocusReason)})
                        }
                        contentItem: ColumnLayout {
                            spacing: 10
                            Label {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: "Fictional records only. Inclusive start-date filters. Booked commitments are not payments or revenue."
                                color: designTokens.cobaltMuted
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                StudioOperationCombo {
                                    id: reportKind; objectName: "reportKind"
                                    Accessible.name: "Report dataset"
                                    Layout.fillWidth: true
                                    model: ["RENTALS","RESERVATIONS","MAINTENANCE"]
                                    onCurrentIndexChanged: reportActions.invalidate()
                                }
                                StudioOperationCombo {
                                    id: reportStatus; objectName: "reportStatus"
                                    Accessible.name: "Report status"
                                    Layout.fillWidth: true
                                    model: reportActions.statuses(reportKind.currentText)
                                    onCurrentIndexChanged: reportActions.invalidate()
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                AccessibleTextField {
                                    cobaltStyle: true
                                    id: reportFrom; objectName: "reportFrom"
                                    Accessible.name: "Start date from"
                                    placeholderText: "From YYYY-MM-DD"; Layout.fillWidth: true
                                    onTextChanged: reportActions.invalidate()
                                }
                                AccessibleTextField {
                                    cobaltStyle: true
                                    id: reportTo; objectName: "reportTo"
                                    Accessible.name: "Start date to"
                                    placeholderText: "To YYYY-MM-DD"; Layout.fillWidth: true
                                    onTextChanged: reportActions.invalidate()
                                }
                                StudioOperationButton {
                                    objectName: "reportRefresh"; primaryCommand: true; text: "Review report"
                                    onClicked: reportActions.refresh(reportKind.currentText,reportStatus.currentText,reportFrom.text,reportTo.text)
                                }
                            }
                            Label {
                                objectName: "reportSummary"; Layout.fillWidth: true
                                wrapMode: Text.WordWrap; font.bold: true
                                text: reportActions.summary; color: designTokens.cobaltInk
                            }
                            ListView {
                                id: reportRows; objectName: "reportRows"
                                Layout.fillWidth: true; Layout.fillHeight: true
                                clip: true; spacing: 6
                                model: reportActions.rows
                                ScrollBar.vertical: ScrollBar {}
                                delegate: Rectangle {
                                    required property var modelData
                                    width: reportRows.width
                                    height: rowText.implicitHeight + 20
                                    color: window.ice; radius: 6
                                    Label {
                                        id: rowText; anchors.fill: parent; anchors.margins: 10
                                        wrapMode: Text.WordWrap; color: window.ink
                                        text: modelData.label + "\n" + modelData.dates +
                                            (modelData.actual ? " | Returned " + modelData.actual : "") +
                                            (modelData.detail ? " | " + modelData.detail : "")
                                    }
                                }
                            }
                            Label {
                                visible: reportActions.available && reportRows.count === 0
                                text: "No records match the reviewed filters."
                                color: designTokens.cobaltMuted
                            }
                            DomainMessage { Layout.fillWidth: true; text: reportActions.message }
                            RowLayout {
                                Layout.fillWidth: true
                                StudioOperationButton {
                                    id: reportExportButton
                                    objectName: "reportExport"; primaryCommand: true; text: "Save CSV"
                                    enabled: reportActions.available
                                    onClicked: reportCsvPicker.open()
                                }
                                Item { Layout.fillWidth: true }
                                StudioOperationButton { objectName: "reportClose"; text: "Close"; onClicked: reportDialog.close() }
                            }
                            Label { text: "Workspace preferences"; font.bold: true; color: designTokens.cobaltInk }
                            Label {
                                visible: !reportActions.preferencesAvailable
                                text: "Saved preferences unavailable. Save explicitly to replace them."
                                color: designTokens.cobaltMuted
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: "Fleet view"; color: designTokens.cobaltInk }
                                StudioOperationCombo {
                                    id: reportFleetView; objectName: "reportFleetView"
                                    Accessible.name: "Preferred Fleet view"; model: ["Gallery","Table"]
                                }
                                StudioOperationButton {
                                    objectName: "reportSavePreferences"; text: "Save report and Fleet preferences"
                                    onClicked: {
                                        if(reportActions.savePreferences(reportKind.currentText,reportStatus.currentText,reportFleetView.currentText))
                                            window.gallery = reportFleetView.currentText === "Gallery"
                                    }
                                }
                            }
                        }
                    }
                    Dialog {
                        id: operationsDialog
                        objectName: "operationsDialog"
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        width: Math.min(760,window.width-64)
                        height: Math.min(640,window.height-64)
                        title: "Rental operations"
                        modal: true
                        focus: true
                        padding: 14
                        background: Rectangle {
                            color: designTokens.surface
                            border.color: designTokens.cobaltBorder
                            radius: 10
                        }
                        header: StudioOperationHeader {
                            heading: operationsDialog.title
                        }
                        standardButtons: Dialog.NoButton
                        closePolicy: Popup.CloseOnEscape
                        property string pending: ""
                        readonly property string selectedId: maintenancePicker.currentValue || ""
                        readonly property var selectedMaintenance: {
                            const rows=operationsActions.maintenance
                            for(let i=0;i<rows.length;i++)if(rows[i].id===selectedId)return rows[i]
                            return ({})
                        }
                        onSelectedIdChanged: pending=""
                        onOpened: {
                            operationsFormScroll.contentY = 0
                            operationsActions.refresh()
                            extensionRental.currentIndex=-1
                            extensionEnd.clear()
                            maintenanceVehicle.clear()
                            maintenanceStart.text=operationsActions.todayText
                            maintenanceEnd.clear()
                            maintenanceReason.currentIndex=-1
                            maintenancePicker.currentIndex=-1
                            pending=""
                            operationsRefreshButton.forceActiveFocus(Qt.TabFocusReason)
                        }
                        onClosed: {
                            operationsActions.discardReview()
                            Qt.callLater(function(){if(operationsOpen.visible)operationsOpen.forceActiveFocus(Qt.TabFocusReason)})
                        }
                        // Keep cancellation reachable while the form scrolls; advertise overflow.
                        footer: Item {
                            implicitHeight: 52
                            Label {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                color: designTokens.cobaltMuted
                                text: "Scroll for more records and actions"
                                visible: operationsFormScroll.contentHeight > operationsFormScroll.height + 1
                            }
                            StudioOperationButton {
                                objectName: "operationsClose"
                                text: "Close"
                                Accessible.name: "Close rental operations"
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                height: 44
                                onClicked: operationsDialog.close()
                            }
                        }
                        contentItem: Flickable {
                            id: operationsFormScroll
                            objectName: "operationsFormScroll"
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            contentWidth: width
                            contentHeight: Math.max(height, operationsFormContent.implicitHeight + 8)
                            ScrollBar.vertical: ScrollBar {
                                policy: operationsFormScroll.contentHeight > operationsFormScroll.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                            }
                            onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
                            Connections {
                                target: window
                                function onActiveFocusItemChanged() {
                                    if (!operationsDialog.visible) return
                                    const focused = window.activeFocusItem
                                    let ancestor = focused
                                    while (ancestor && ancestor !== operationsFormContent)
                                        ancestor = ancestor.parent
                                    if (!focused || !ancestor) return
                                    const top = focused.mapToItem(operationsFormScroll.contentItem, 0, 0).y
                                    const bottom = top + focused.height
                                    if (top < operationsFormScroll.contentY)
                                        operationsFormScroll.contentY = Math.max(0, top - 8)
                                    else if (bottom > operationsFormScroll.contentY + operationsFormScroll.height)
                                        operationsFormScroll.contentY = Math.min(operationsFormScroll.contentHeight - operationsFormScroll.height,
                                            bottom - operationsFormScroll.height + 8)
                                }
                            }
                            ColumnLayout {
                                id: operationsFormContent
                                width: Math.max(0, operationsFormScroll.width - 16)
                                height: implicitHeight
                                spacing: 9
                                Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: designTokens.cobaltMuted; text: "Fictional operations only. Charges are booked commitments, not payments. Maintenance dates include the start and exclude the end." }
                                StudioOperationButton {
                                    id: operationsRefreshButton
                                    text: "Refresh records"
                                    objectName: "operationsRefresh"
                                    Accessible.name: "Refresh rental operations records"
                                    onClicked: {operationsDialog.pending="";operationsActions.refresh()}
                                }
                                Label { visible: !operationsActions.available; text: "Operations data unavailable."; color: designTokens.cobaltWarning }
                                Label { text: "RENTAL EXTENSION"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                StudioOperationCombo {
                                    id: extensionRental
                                    displayText: currentIndex >= 0 ? currentText : "Select active rental"
                                    objectName: "extensionRental"
                                    Layout.fillWidth: true
                                    model: operationsActions.activeRentals
                                    textRole: "label"; valueRole: "id"
                                    Accessible.name: "Active rental for extension"
                                    onActivated: operationsActions.discardReview()
                                }
                                AccessibleTextField {
                                    cobaltStyle: true
                                    id: extensionEnd
                                    objectName: "extensionEnd"
                                    Layout.fillWidth: true
                                    fieldPurpose: "New expected return date"
                                    placeholderText: "New return YYYY-MM-DD"
                                    onTextEdited: operationsActions.discardReview()
                                }
                                RowLayout {
                                    StudioOperationButton {
                                        objectName: "extensionPreview"
                                        text: "Review extension"
                                        enabled: operationsActions.available && extensionRental.currentIndex>=0
                                        onClicked: operationsActions.previewExtension(extensionRental.currentValue,extensionEnd.text)
                                    }
                                    StudioOperationButton {
                                        objectName: "extensionConfirm"; primaryCommand: true
                                        text: "Confirm extension"
                                        enabled: operationsActions.canConfirm
                                        onClicked: operationsActions.confirmExtension()
                                    }
                                }
                                Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: operationsActions.quoteText; color: designTokens.cobaltInk }
                                Label { text: "SCHEDULE MAINTENANCE"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                AccessibleTextField {
                                    cobaltStyle: true
                                    id: maintenanceVehicle
                                    objectName: "maintenanceVehicle"
                                    fieldPurpose: "Vehicle ID for maintenance"
                                    placeholderText: "Vehicle ID, e.g. C003"
                                    Layout.fillWidth: true
                                    onTextChanged: operationsDialog.pending=""
                                }
                                StudioOperationCombo {
                                    id: maintenanceReason
                                    displayText: currentIndex >= 0 ? currentText : "Select maintenance reason"
                                    objectName: "maintenanceReason"
                                    Layout.fillWidth: true
                                    model: ["Service","Tyres","Repair"]
                                    Accessible.name: "Maintenance reason"
                                    onCurrentIndexChanged: operationsDialog.pending=""
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    AccessibleTextField {
                                    cobaltStyle: true
                                        id: maintenanceStart
                                        objectName: "maintenanceStart"
                                        fieldPurpose: "Maintenance start date"
                                        placeholderText: "Start YYYY-MM-DD"
                                        Layout.fillWidth: true
                                        onTextChanged: operationsDialog.pending=""
                                    }
                                    AccessibleTextField {
                                    cobaltStyle: true
                                        id: maintenanceEnd
                                        objectName: "maintenanceEnd"
                                        fieldPurpose: "Maintenance end date"
                                        placeholderText: "End YYYY-MM-DD"
                                        Layout.fillWidth: true
                                        onTextChanged: operationsDialog.pending=""
                                    }
                                }
                                StudioOperationButton {
                                    objectName: "maintenanceSchedule"
                                    text: operationsDialog.pending==="schedule"?"Confirm maintenance":"Review maintenance"
                                    enabled: operationsActions.available && maintenanceReason.currentIndex>=0 && maintenanceVehicle.text.trim()!=="" && maintenanceStart.text!=="" && maintenanceEnd.text!==""
                                    onClicked: {
                                        if(operationsDialog.pending!=="schedule"){operationsDialog.pending="schedule";return}
                                        operationsDialog.pending=""
                                        operationsActions.schedule(maintenanceVehicle.text,["SERVICE","TYRES","REPAIR"][maintenanceReason.currentIndex],maintenanceStart.text,maintenanceEnd.text)
                                    }
                                }
                                DomainMessage { Layout.fillWidth: true; text: operationsActions.message }
                                Label { text: "MAINTENANCE RECORDS"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                StudioOperationCombo {
                                    id: maintenancePicker
                                    displayText: currentIndex >= 0 ? currentText : "Select maintenance record"
                                    objectName: "maintenancePicker"
                                    Layout.fillWidth: true
                                    model: operationsActions.maintenance.map(function(m){return {id:m.id,label:"#"+m.id+" · "+m.vehicle+" · "+m.reason+" · "+m.status}})
                                    textRole: "label"; valueRole: "id"
                                    Accessible.name: "Maintenance record"
                                    onActivated: operationsDialog.pending=""
                                }
                                Label {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap; color: designTokens.cobaltInk
                                    text: operationsDialog.selectedMaintenance.id ? operationsDialog.selectedMaintenance.start+" to "+operationsDialog.selectedMaintenance.end+" · "+operationsDialog.selectedMaintenance.status : "Select a maintenance record."
                                }
                                RowLayout {
                                    StudioOperationButton {
                                        objectName: "maintenanceCancel"
                                        text: operationsDialog.pending==="cancel"?"Confirm cancellation":"Cancel maintenance"
                                        enabled: operationsActions.available&&operationsDialog.selectedMaintenance.canCancel===true
                                        onClicked: {if(operationsDialog.pending!=="cancel"){operationsDialog.pending="cancel";return}operationsDialog.pending="";operationsActions.resolve(operationsDialog.selectedId,false)}
                                    }
                                    StudioOperationButton {
                                        objectName: "maintenanceComplete"
                                        text: operationsDialog.pending==="complete"?"Confirm completion":"Complete maintenance"
                                        enabled: operationsActions.available&&operationsDialog.selectedMaintenance.canComplete===true
                                        onClicked: {if(operationsDialog.pending!=="complete"){operationsDialog.pending="complete";return}operationsDialog.pending="";operationsActions.resolve(operationsDialog.selectedId,true)}
                                    }
                                }
                                Label { text: "EXTENSION HISTORY"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                Label {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap; color: designTokens.cobaltMuted
                                    text: operationsActions.extensions.length ? operationsActions.extensions.map(function(e){return e.rental+" · "+e.from+" to "+e.to+" · R "+e.previous+" + R "+e.additional}).join("\n") : "No recorded extensions."
                                }
                                Label { text: "INSPECTION HISTORY"; font.weight: Font.DemiBold; color: designTokens.cobaltInk }
                                Label {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap; color: designTokens.cobaltMuted
                                    text: operationsActions.inspections.length ? operationsActions.inspections.map(function(i){return i.rental+" · "+i.phase+" · "+i.condition+" · "+i.date}).join("\n") : "No recorded inspections. Earlier contracts have no fabricated condition."
                                }
                            }
                        }
                    }
                    Dialog {
                        id: bookingDialog
                        objectName: "rentalBookingDialog"
                        title: "New rental"
                        modal: true
                        focus: true
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        width: Math.min(970, window.width - 64)
                        padding: 18
                        background: Rectangle {
                            radius: 12
                            color: designTokens.surface
                            border.color: designTokens.cobaltBorder
                        }
                        header: Item {
                            implicitHeight: 76
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 18
                                anchors.rightMargin: 18
                                anchors.topMargin: 14
                                anchors.bottomMargin: 6
                                spacing: 3
                                Label {
                                    text: "RENTINMOTION  /  RENTAL OPERATIONS"
                                    font.pixelSize: 10
                                    font.letterSpacing: 1.3
                                    font.weight: Font.DemiBold
                                    color: designTokens.cobaltAccent
                                }
                                Label {
                                    text: bookingDialog.title
                                    font.pixelSize: 29
                                    font.weight: Font.DemiBold
                                    color: designTokens.cobaltInk
                                }
                            }
                        }
                        standardButtons: Dialog.NoButton
                        closePolicy: Popup.CloseOnEscape
                        onOpened: {
                            bookingCondition.currentIndex=-1
                            Qt.callLater(function(){if(bookingDialog.visible)bookingVehicleId.forceActiveFocus(Qt.TabFocusReason)})
                        }
                        onClosed: {
                            // All exits, including Escape and title-bar dismissal,
                            // must forget uncommitted contact fields and C++ quote.
                            // Only a confirmed C++ commit can leave a receipt.
                            bookingActions.discardPreview()
                            bookingCustomer.clear()
                            bookingPhone.clear()
                            if (window.bookingReceiptNotice === "")
                                window.bookingCancelledNotice = "Booking cancelled. No rental saved."
                            Qt.callLater(function() {
                                if (appSidebar.primaryAction.visible &&
                                        appSidebar.primaryAction.enabled)
                                    appSidebar.primaryAction.forceActiveFocus(Qt.TabFocusReason)
                            })
                        }
                        contentItem: ColumnLayout {
                            spacing: 12
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: "01 / DETAILS"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 11
                                    color: designTokens.cobaltAccent
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: "02 / REVIEW"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 11
                                    color: bookingActions.canConfirm ? designTokens.cobaltAccent : designTokens.cobaltMuted
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: "03 / CONFIRM"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 11
                                    color: designTokens.cobaltMuted
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            GridLayout {
                                objectName: "bookingWorkSurface"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 16
                                rowSpacing: 10
                                ColumnLayout {
                                    objectName: "bookingFormPanel"
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignTop
                                    Layout.preferredWidth: 510
                                    Layout.minimumWidth: 360
                                    spacing: 8
                                    Label {
                                        text: "Booking details"
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 21
                                        font.weight: Font.DemiBold
                                    }
                                    Label {
                                        text: "No booking is created until you confirm the rental."
                                        color: designTokens.cobaltMuted
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                    }
                            RowLayout {
                                Label { text: "Vehicle ID"; color: designTokens.cobaltInk; Layout.preferredWidth: 76 }
                                AccessibleTextField {
                                    id: bookingVehicleId
                                    cobaltStyle: true
                                    fieldPurpose: "Vehicle ID for rental quote"
                                    objectName: "bookingVehicleId"
                                    Layout.fillWidth: true
                                    placeholderText: "C001"
                                    onTextEdited: bookingActions.discardPreview()
                                }
                                Label { text: "Days"; color: designTokens.cobaltInk }
                                SpinBox {
                                    id: bookingDays
                                    objectName: "bookingDays"
                                    from: 1; to: 365; value: 2
                                    editable: true
                                    Accessible.name: "Rental days"
                                    onValueModified: bookingActions.discardPreview()
                                }
                            }
                            Button {
                                id: bookingPreviewButton
                                objectName: "bookingPreviewButton"
                                enabled: !primarySqliteWorkspace || (fleet.snapshotAvailable && rentalsModel.snapshotAvailable)
                                text: bookingActions.needsFreshQuote ? "Refresh quote" : "Preview quote"
                                Layout.fillWidth: true
                                Layout.minimumHeight: 44
                                hoverEnabled: true
                                background: Rectangle {
                                    radius: 6
                                    color: bookingPreviewButton.hovered ? designTokens.cobaltSelection : "#FFFFFF"
                                    border.color: bookingPreviewButton.activeFocus ? designTokens.cobaltInk : designTokens.cobaltAccent
                                    border.width: bookingPreviewButton.activeFocus ? 3 : 1
                                }
                                contentItem: Text {
                                    text: bookingPreviewButton.text
                                    color: designTokens.cobaltAccent
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                activeFocusOnTab: true
                                Accessible.name: bookingActions.needsFreshQuote
                                    ? "Refresh outdated rental quote" : "Preview quote"
                                Accessible.description: bookingActions.needsFreshQuote
                                    ? "The previous quote cannot be confirmed. Review current availability and price."
                                    : "Review the quote before confirming the booking."
                                onClicked: bookingActions.preview(bookingVehicleId.text, bookingDays.value)
                            }
                            // A declined confirmation must be explained inside
                            // the still-open dialog, not behind its modal shade.
                            DomainMessage {
                                objectName: "bookingDialogFeedback"
                                // Keep the feedback control discoverable before any quote exists.
                                text: bookingActions.lastMessage
                            }
                            Label {
                                text: persistentFictionalDemo
                                      ? "This session uses a preset contact."
                                      : "Use sample contact details for this booking."
                                color: designTokens.cobaltMuted; wrapMode: Text.WordWrap
                            }
                            AccessibleTextField {
                                id: bookingCustomer
                                    cobaltStyle: true
                                fieldPurpose: "Customer name"
                                objectName: "bookingCustomer"
                                Layout.fillWidth: true
                                placeholderText: "Customer name"
                                enabled: !persistentFictionalDemo
                            }
                            AccessibleTextField {
                                id: bookingPhone
                                    cobaltStyle: true
                                fieldPurpose: "Contact number"
                                objectName: "bookingPhone"
                                Layout.fillWidth: true
                                placeholderText: "Contact number"
                                enabled: !persistentFictionalDemo
                            }
                            Label {
                                visible: operationsActions.supported
                                text: "Checkout inspection"
                                color: designTokens.cobaltInk
                                font.weight: Font.DemiBold
                            }
                            ComboBox {
                                id: bookingCondition
                                objectName: "bookingInspectionCondition"
                                visible: operationsActions.supported
                                Layout.fillWidth: true
                                Layout.minimumHeight: 44
                                model: ["Good","Minor wear","Needs attention"]
                                currentIndex: -1
                                Accessible.name: "Checkout inspection condition"
                            }
                                }
                                Rectangle {
                                    id: bookingQuoteCard
                                    objectName: "bookingQuotePanel"
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignTop
                                    Layout.preferredWidth: 320
                                    Layout.minimumWidth: 250
                                    implicitHeight: quotePanelContent.implicitHeight + 24
                                    color: designTokens.grandTourNavy
                                    border.color: "#303846"
                                    radius: 10
                                    readonly property string vehicleKey: bookingVehicleId.text.trim().toUpperCase()
                                    readonly property string modelName: fleet.vehicleNames[vehicleKey] || ""
                                    ColumnLayout {
                                        id: quotePanelContent
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 12
                                        spacing: 8
                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: window.height < 740 ? 100 : 126
                                            color: "#262D38"
                                            radius: 6
                                            clip: true
                                            Image {
                                                id: bookingReferencePhoto
                                                objectName: "bookingReferencePhoto"
                                                anchors.fill: parent
                                                source: bookingQuoteCard.modelName !== "" &&
                                                        fleetPhotos.revision >= 0 &&
                                                        fleetPhotos.hasPhoto(bookingQuoteCard.vehicleKey)
                                                    ? "image://fleetphotos/" + bookingQuoteCard.vehicleKey +
                                                      "?v=" + fleetPhotos.revision : ""
                                                fillMode: Image.PreserveAspectFit
                                                asynchronous: true
                                                visible: source !== "" && status === Image.Ready
                                                Accessible.ignored: true
                                            }
                                            Label {
                                                anchors.centerIn: parent
                                                width: parent.width - 20
                                                visible: !bookingReferencePhoto.visible
                                                text: bookingQuoteCard.modelName === ""
                                                    ? "Enter a valid vehicle ID"
                                                    : "Reference photo unavailable"
                                                horizontalAlignment: Text.AlignHCenter
                                                wrapMode: Text.WordWrap
                                                color: "#C3CAD5"
                                            }
                                        }
                                        Label {
                                            visible: bookingReferencePhoto.visible
                                            text: "MODEL REFERENCE · NOT A UNIT PHOTO"
                                            font.pixelSize: 9
                                            color: "#C3CAD5"
                                            Layout.fillWidth: true
                                            wrapMode: Text.WordWrap
                                        }
                                        Label {
                                            text: bookingActions.canConfirm ? "02 / REVIEWED QUOTE" : "01 / QUOTE PREVIEW"
                                            font.pixelSize: 10
                                            font.letterSpacing: 1
                                            font.weight: Font.DemiBold
                                            color: "#A9C8FF"
                                        }
                                        Label {
                                            objectName: "bookingReferenceName"
                                            text: bookingQuoteCard.modelName !== "" ? bookingQuoteCard.modelName : "Vehicle not selected"
                                            color: "#FFFFFF"
                                            font.pixelSize: 22
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                            wrapMode: Text.WordWrap
                                        }
                                        DomainMessage {
                                            objectName: "bookingQuoteSummary"
                                            emphasized: bookingActions.canConfirm
                                            color: "#F1F5F9"
                                            text: bookingActions.quoteSummary !== ""
                                                ? bookingActions.quoteSummary
                                                : "Enter a vehicle and duration, then preview the current quote."
                                        }
                                        Label {
                                            text: "Booked value · not a payment"
                                            color: "#C3CAD5"
                                            font.pixelSize: 11
                                            Layout.fillWidth: true
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Button {
                                    id: bookingCancelButton
                                    objectName: "bookingCancelButton"
                                    text: "Cancel"
                                    Layout.minimumWidth: 104
                                    Layout.minimumHeight: 44
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: bookingCancelButton.hovered ? ice : "#FFFFFF"
                                        border.color: bookingCancelButton.activeFocus ? navy : designTokens.cobaltBorder
                                        border.width: bookingCancelButton.activeFocus ? 3 : 1
                                    }
                                    contentItem: Text {
                                        text: bookingCancelButton.text
                                        color: designTokens.cobaltInk
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    activeFocusOnTab: true
                                    onClicked: bookingDialog.close()
                                }
                                Item { Layout.fillWidth: true }
                                Button {
                                    id: bookingConfirmButton
                                    objectName: "bookingConfirmButton"
                                    text: "Confirm booking"
                                    Layout.minimumWidth: 168
                                    Layout.minimumHeight: 44
                                    enabled: bookingActions.canConfirm && (!operationsActions.supported || bookingCondition.currentIndex>=0) && (!primarySqliteWorkspace || (fleet.snapshotAvailable && rentalsModel.snapshotAvailable))
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: !bookingConfirmButton.enabled ? designTokens.cobaltDisabled :
                                               bookingConfirmButton.down ? designTokens.cobaltPressed :
                                               bookingConfirmButton.hovered ? designTokens.cobaltHover : designTokens.cobaltAccent
                                        border.color: designTokens.cobaltInk
                                        border.width: bookingConfirmButton.activeFocus ? 3 : 0
                                    }
                                    contentItem: Text {
                                        text: bookingConfirmButton.text
                                        font.bold: true
                                        color: bookingConfirmButton.enabled ? "#FFFFFF" : ink
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    activeFocusOnTab: true
                                    onClicked: {
                                        const name=persistentFictionalDemo ? "Fictional Demo Session" : bookingCustomer.text
                                        const phone=persistentFictionalDemo ? "0000000000" : bookingPhone.text
                                        const saved=operationsActions.supported ? bookingActions.confirmInspected(name,phone,["GOOD","MINOR_WEAR","NEEDS_ATTENTION"][bookingCondition.currentIndex]) : bookingActions.confirm(name,phone)
                                        if (saved) {
                                            window.bookingReceiptNotice = bookingActions.lastMessage
                                            bookingCustomer.clear()
                                            bookingPhone.clear()
                                            bookingDialog.close()
                                        } else if (bookingActions.needsFreshQuote) {
                                            // A disabled Confirm can trigger Qt's own fallback
                                            // focus assignment in this same input event. Return
                                            // focus only after that change has settled.
                                            Qt.callLater(function() {
                                                if (bookingDialog.visible && bookingActions.needsFreshQuote)
                                                    bookingPreviewButton.forceActiveFocus(Qt.TabFocusReason)
                                            })
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ConfirmActionDialog {
                        id: returnConfirmation
                        cobaltStyle: true
                        objectName: "rentalReturnDialog"
                        // Never let a live selection swap the target reviewed
                        // in this modal. The C++ controller repeats the ID guard.
                        property string targetId: ""
                        property bool reviewInvalidated: false
                        property string reviewInvalidationReason: ""
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        title: "Confirm rental return"
                        conditionRequired: operationsActions.supported
                        question: "Mark " + returnConfirmation.targetId + " as returned today?" +
                                  (returnConfirmation.reviewInvalidated
                                      ? "\n" + returnConfirmation.reviewInvalidationReason +
                                        " Close and reopen to review this return."
                                      : "")
                        acceptText: "Confirm return"
                        acceptName: "rentalReturnConfirm"
                        cancelName: "rentalReturnCancel"
                        canAccept: returnConfirmation.targetId !== "" &&
                                   !returnConfirmation.reviewInvalidated &&
                                   returnConfirmation.targetId === rentalsModel.selectedRentalId &&
                                   rentalActions.canReturnSelected
                        restoreFocusTo: returnSelectedButton
                        fallbackFocusTo: rentalList
                        onConfirmed: {
                            const saved = operationsActions.supported ? rentalActions.returnInspectedFor(returnConfirmation.targetId,returnConfirmation.conditionCode) : rentalActions.returnSelectedFor(returnConfirmation.targetId)
                            window.returnOutcomeSucceeded = saved
                            window.returnOutcomeNotice = rentalActions.lastReturnMessage
                        }
                    }
                    ConfirmActionDialog {
                        id: archiveConfirmation
                        cobaltStyle: true
                        objectName: "rentalArchiveDialog"
                        property string targetId: ""
                        property bool reviewInvalidated: false
                        property string reviewInvalidationReason: ""
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        title: "Archive returned rental"
                        question: "Move " + archiveConfirmation.targetId +
                                  " to archived history? The record will not be deleted." +
                                  (archiveConfirmation.reviewInvalidated
                                      ? "\n" + archiveConfirmation.reviewInvalidationReason +
                                        " Close and reopen to review this archive."
                                      : "")
                        acceptText: "Confirm archive"
                        acceptName: "rentalArchiveConfirm"
                        cancelName: "rentalArchiveCancel"
                        canAccept: archiveConfirmation.targetId !== "" &&
                                   !archiveConfirmation.reviewInvalidated &&
                                   archiveConfirmation.targetId === rentalsModel.selectedRentalId &&
                                   archiveActions.canArchiveSelected
                        restoreFocusTo: archiveActionButton
                        fallbackFocusTo: rentalList
                        onConfirmed: archiveActions.archiveSelectedFor(archiveConfirmation.targetId)
                    }
                    P6ArchivedDeleteDialog {
                        id: archivedDeleteDialog
                        objectName: "rentalDeleteArchivedDialog"
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        command: archivedDelete
                        rentals: rentalsModel
                        focusReturn: deleteArchivedButton
                        fallbackFocusReturn: rentalList
                    }
                    DomainMessage {
                        objectName: "rentalDeleteMessage"
                            visible: text !== ""
                        text: archivedDelete.lastMessage
                    }
                    DomainMessage {
                        objectName: "rentalArchiveMessage"
                            visible: text !== ""
                        text: archiveActions.lastArchiveMessage
                    }
                    // Quality-first compact desktop layout: filters and
                    // rental ID lookup have separate, predictable rows.
                    // This is presentation only. C++ still owns all filters,
                    // record selection, persisted operations and validation.
                    Rectangle {
                        objectName: "rentalSummaryStrip"
                        Layout.fillWidth: true
                        implicitHeight: rentalSummaryGrid.implicitHeight + 2
                        color: "transparent"
                        radius: 0
                        clip: true
                    GridLayout {
                        id: rentalSummaryGrid
                        objectName: "rentalEditorialSummary"
                        anchors.fill: parent
                        anchors.margins: 1
                        columns: rentalsPageScroll.narrowRentals ? 2 : 4
                        rowSpacing: 8
                        columnSpacing: 8
                        Repeater {
                            model: [
                                { id: "rentalMetricActive", label: "ACTIVE CONTRACTS", count: rentalsModel.activeCount, tint: designTokens.cobaltAccent, money: false, icon: "key-round" },
                                { id: "rentalMetricOverdue", label: "OVERDUE RETURNS", count: rentalsModel.overdueCount, tint: designTokens.cobaltWarning, money: false, icon: "clock-3" },
                                { id: "rentalMetricHistory", label: "RETURNED / ARCHIVED", count: rentalsModel.historyCount, tint: designTokens.cobaltInk, money: false, icon: "layers" },
                                { id: "rentalMetricBookedValue", label: "ACTIVE BOOKED VALUE", count: rentalsModel.activeBookedValue, tint: designTokens.cobaltAccent, money: true, icon: "database" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                objectName: modelData.id
                                readonly property double metricValue: modelData.count
                                Layout.fillWidth: true
                                Layout.preferredHeight: window.height < 800 ? 66 : 74
                                radius: 8
                                color: designTokens.surface
                                border.width: 1
                                border.color: designTokens.cobaltBorder
                                Accessible.role: Accessible.StaticText
                                Accessible.name: modelData.label + ": " +
                                    (!rentalsModel.snapshotAvailable ? "Unavailable" :
                                     (modelData.money ? window.exactMoney(rentalsModel.activeBookedValueText)
                                                      : String(modelData.count)))
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: window.height < 800 ? 8 : 10
                                    spacing: 3
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Label {
                                            text: modelData.label
                                            color: designTokens.secondaryText
                                            font.pixelSize: window.height < 800 ? 11 : 12
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                        
                                    }
                                    Label {
                                        text: !rentalsModel.snapshotAvailable ? "Unavailable" :
                                            modelData.money
                                                ? window.exactMoney(rentalsModel.activeBookedValueText)
                                                : String(modelData.count)
                                        color: modelData.tint
                                        font.family: designTokens.shellFontFamily
                                        font.pixelSize: !rentalsModel.snapshotAvailable ? 14 : (window.height < 800 ? 26 : 32)
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                    }
                    GridLayout {
                        objectName: "rentalContractWorkspace"
                        Layout.fillWidth: true
                        // Grand Tour: contract detail on the left at desktop widths;
                        // narrow single-column reading order remains register first.
                        layoutDirection: rentalsPageScroll.narrowRentals ? Qt.LeftToRight : Qt.RightToLeft
                        columns: rentalsPageScroll.narrowRentals ? 1 : 2
                        rowSpacing: 12
                        columnSpacing: 12
                        ColumnLayout {
                            objectName: "rentalRegisterColumn"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: window.height < 800 ? 8 : 10
                    Rectangle {
                        id: rentalRecordsPanel
                        objectName: "rentalRecordsPanel"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        // Source-backed register density: do not reserve a tall
                        // empty list for zero, one or two visible contracts.
                        // Preserve full scroll capacity once the list grows;
                        // no rental data or selection logic is changed.
                        readonly property bool sparseRegister: rentalsModel.count <= 2
                        // UX-S1 native focus/scroll constraints require
                        // >=160px visible list and >=90px compact-page range.
                        // Measured c14b12ce 470/520 broke both on Linux/Windows.
                        Layout.preferredHeight: rentalsPageScroll.narrowRentals
                            ? (sparseRegister ? 420 : 580)
                            : window.height < 800
                            ? (sparseRegister ? 605 : 620)
                            : (sparseRegister ? 495 : 510)
                        // Keep tested scroll and ListView geometry, while the
                        // white surface ends with the final displayed contract.
                        color: sparseRegister ? designTokens.canvas : designTokens.surface
                        radius: 10
                        border.color: sparseRegister ? "transparent" : designTokens.cobaltBorder
                        border.width: sparseRegister ? 0 : 1
                        Rectangle {
                            id: rentalSparseSurface
                            objectName: "rentalSparseSurface"
                            visible: rentalRecordsPanel.sparseRegister
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: Math.min(parent.height,
                                Math.max(0, 14 + rentalSelectionRow.y +
                                    rentalSelectionRow.height + 14))
                            color: designTokens.surface
                            radius: 10
                            border.color: designTokens.cobaltBorder
                            border.width: 1
                            Accessible.ignored: true
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10
                            z: 1
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    objectName: "rentalSectionHeading"
                                    text: "Contract Register"
                                    color: designTokens.cobaltInk
                                    font.pixelSize: window.height < 800 ? 20 : 24
                                    font.weight: Font.DemiBold
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    objectName: "rentalRegisterCount"
                                    text: rentalsModel.count + (rentalsModel.count === 1 ?
                                          " record shown" : " records shown")
                                    color: designTokens.cobaltMuted
                                    font.pixelSize: 12
                                    Accessible.name: text
                                }
                                // Single create command is in the sidebar.
                                // Preserve register count, row and filters.
                            }
                    Rectangle {
                        objectName: "rentalFilterPanel"
                        Layout.fillWidth: true
                        implicitHeight: rentalToolbar.implicitHeight + 10
                        radius: 6
                        color: "#F0F3F7"
                        border.width: 1
                        border.color: designTokens.cobaltBorder
                    ColumnLayout {
                        id: rentalToolbar
                        objectName: "rentalToolbar"
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4
                        
                        RowLayout {
                            objectName: "rentalStatusRow"
                            Layout.fillWidth: true
                            spacing: 8
                            Label {
                                text: "Status"
                                color: designTokens.cobaltMuted
                                font.pixelSize: 12
                                Accessible.name: "Filter rentals by status"
                            }
                            Repeater {
                                // History remains a combined view; Returned
                                // and Archived have distinct C++ lifecycle filters.
                                model: ["All", "Active", "Returned", "Archived", "History"]
                                id: rentalStatusRepeater
                                delegate: Button {
                                    required property string modelData
                                    required property int index
                                    objectName: "rentalFilter" + modelData
                                    text: modelData
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    Keys.onPressed: (event) => window.rentalStatusKey(event,index)
                                    onActiveFocusChanged: {
                                        if (activeFocus) window.lastRentalStatusFocus = index
                                    }
                                    Layout.minimumHeight: 44
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: modelData + " rentals"
                                    Accessible.checkable: true
                                    Accessible.checked: rentalsModel.statusFilter === modelData
                                    Accessible.description: "Filter rentals by lifecycle status"
                                    onClicked: rentalsModel.statusFilter = modelData
                                    background: Rectangle {
                                        radius: 6
                                        color: rentalsModel.statusFilter === parent.modelData ? designTokens.cobaltSelection :
                                               parent.hovered ? designTokens.quietSurface : designTokens.canvas
                                        border.width: parent.activeFocus ? designTokens.focusWidth :
                                                      (rentalsModel.statusFilter === parent.modelData ? 1 : 0)
                                        border.color: parent.activeFocus ? designTokens.cobaltInk : designTokens.cobaltAccent
                                    }
                                    contentItem: Text {
                                        text: parent.text
                                        color: rentalsModel.statusFilter === parent.modelData ? designTokens.cobaltAccent : designTokens.cobaltInk
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.bold: rentalsModel.statusFilter === parent.modelData
                                    }
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                // Keep the source-backed count visible for
                                // operators and native filter/keyboard tests.
                                // Compact wording avoids squeezing five filters.
                                objectName: "rentalVisibleCount"
                                text: window.height < 800
                                    ? rentalsModel.count + " matching"
                                    : rentalsModel.count + (rentalsModel.count === 1
                                          ? " matching contract" : " matching contracts")
                                color: designTokens.cobaltMuted
                                font.pixelSize: window.height < 800 ? 10 : 12
                                Accessible.name: text
                            }
                        }
                        // Status above; due timing and ID lookup share a
                        // second toolbar line, retaining native tab/focus order.
                        RowLayout {
                            objectName: "rentalSecondaryFilterRow"
                            Layout.fillWidth: true
                            spacing: 10
                        RowLayout {
                            objectName: "rentalDueRow"
                            Layout.fillWidth: false
                            spacing: 8
                            Label {
                                text: "Return timing"
                                color: designTokens.cobaltMuted
                                font.pixelSize: 12
                                Accessible.name: "Filter active rentals by due date"
                            }
                            Repeater {
                                // Derived from typed C++ due state; selection only.
                                model: [
                                    { value: "Overdue", label: "Overdue" },
                                    { value: "DueToday", label: "Due today" }
                                ]
                                id: rentalDueRepeater
                                delegate: Button {
                                    required property var modelData
                                    required property int index
                                    objectName: "rentalFilter" + modelData.value
                                    text: modelData.label
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    Keys.onPressed: (event) => window.rentalDueKey(event,index)
                                    onActiveFocusChanged: {
                                        if (activeFocus) window.lastRentalDueFocus = index
                                    }
                                    Layout.minimumHeight: 44
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.name: modelData.label + " rentals"
                                    Accessible.checkable: true
                                    Accessible.checked: rentalsModel.statusFilter === modelData.value
                                    Accessible.description: "Filter active rentals by return timing, without changing records"
                                    onClicked: rentalsModel.statusFilter = modelData.value
                                    background: Rectangle {
                                        radius: 6
                                        color: rentalsModel.statusFilter === parent.modelData.value
                                               ? designTokens.warningSurface :
                                               parent.hovered ? designTokens.quietSurface : designTokens.canvas
                                        border.width: parent.activeFocus ? designTokens.focusWidth :
                                                      (rentalsModel.statusFilter === parent.modelData.value ? 1 : 0)
                                        border.color: parent.activeFocus ? navy : designTokens.cobaltWarning
                                    }
                                    contentItem: Text {
                                        text: parent.text
                                        color: rentalsModel.statusFilter === parent.modelData.value ? designTokens.cobaltWarning : navy
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.bold: rentalsModel.statusFilter === parent.modelData.value
                                    }
                                }
                            }
                        }
                        ColumnLayout {
                            objectName: "rentalLookupRow"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Label {
                                    text: "Search"
                                    color: designTokens.cobaltMuted
                                    font.pixelSize: 12
                                    Accessible.name: "Find rental by rental or vehicle ID"
                                }
                                AccessibleTextField {
                                    id: rentalLookupField
                                    cobaltStyle: true
                                    objectName: "rentalLookupField"
                                    fieldPurpose: "Find rental by rental or vehicle ID"
                                    placeholderText: "Rental or vehicle ID"
                                    // Reserve sufficient width for due controls
                                    // on a 1280px desktop without losing ID lookup.
                                    Layout.preferredWidth: window.width < 1400 ? 160 : 220
                                    Layout.minimumWidth: 120
                                    onTextEdited: window.rentalLookupFeedback = ""
                                    onAccepted: window.findRentalById()
                                    Keys.onPressed: (event) => {
                                        if (event.modifiers !== Qt.NoModifier ||
                                                inputMethodComposing) return
                                        if (event.key === Qt.Key_Up &&
                                                window.focusRentalDue())
                                            event.accepted = true
                                        else if (event.key === Qt.Key_Down &&
                                                 window.enterRentalRecords())
                                            event.accepted = true
                                    }
                                }
                                Button {
                                    id: rentalLookupButton
                                    objectName: "rentalLookupButton"
                                    text: "Find"
                                    activeFocusOnTab: true
                                    Layout.minimumHeight: 44
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: parent.hovered ? designTokens.cobaltSelection : ice
                                        border.width: parent.activeFocus
                                                      ? designTokens.focusWidth : 1
                                        border.color: parent.activeFocus ? navy : designTokens.cobaltBorder
                                    }
                                    Keys.onPressed: (event) => {
                                        if (window.activateFocusedButton(event, rentalLookupButton))
                                            return
                                        if (event.modifiers !== Qt.NoModifier) return
                                        if (event.key === Qt.Key_Left) {
                                            rentalLookupField.forceActiveFocus(Qt.TabFocusReason)
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_Up &&
                                                   window.focusRentalDue())
                                            event.accepted = true
                                        else if (event.key === Qt.Key_Down &&
                                                 window.enterRentalRecords())
                                            event.accepted = true
                                    }
                                    Accessible.name: "Find rental by rental or vehicle ID"
                                    onClicked: window.findRentalById()
                                }
                                Item { Layout.fillWidth: true }
                            }
                            Label {
                                objectName: "rentalLookupFeedback"
                                Layout.fillWidth: true
                                text: window.rentalLookupFeedback
                                visible: text !== ""
                                color: designTokens.cobaltMuted
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                Accessible.name: text
                            }
                        }
                        }
                    }
                    }
                            Item {
                                objectName: "rentalTableHeader"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 24
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 12
                                    Label { objectName: "rentalHeaderId"; text: "RENTAL ID"; color: designTokens.cobaltMuted; font.pixelSize: 11; Layout.preferredWidth: 74; Layout.minimumWidth: 74; Layout.maximumWidth: 74 }
                                    Label { objectName: "rentalHeaderVehicle"; text: "VEHICLE"; color: designTokens.cobaltMuted; font.pixelSize: 11; Layout.fillWidth: true; Layout.minimumWidth: 80; elide: Text.ElideRight }
                                    Label { objectName: "rentalHeaderStatus"; text: "STATUS"; color: designTokens.cobaltMuted; font.pixelSize: 11; Layout.preferredWidth: 100; Layout.minimumWidth: 100; Layout.maximumWidth: 100 }
                                    Label { objectName: "rentalHeaderTiming"; text: "RETURN TIMING"; color: designTokens.cobaltMuted; font.pixelSize: 11; Layout.preferredWidth: 106; Layout.minimumWidth: 106; Layout.maximumWidth: 106; elide: Text.ElideRight }
                                    Label { objectName: "rentalHeaderValue"; text: "BOOKED VALUE"; color: designTokens.cobaltMuted; font.pixelSize: 11; Layout.preferredWidth: 112; Layout.minimumWidth: 112; Layout.maximumWidth: 112; horizontalAlignment: Text.AlignRight }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            Item {
                                id: rentalListViewport
                                objectName: "rentalListViewport"
                                // Keep >=160 logical px for native row readability.
                                // >2 records retain their original scrolling space.
                                Layout.fillWidth: true
                                Layout.fillHeight: !rentalRecordsPanel.sparseRegister
                                Layout.preferredHeight:
                                    rentalRecordsPanel.sparseRegister ? 166 : -1
                            ListView {
                                id: rentalList
                                objectName: "rentalList"
                                anchors.fill: parent
                                clip: true
                                spacing: 7
                                activeFocusOnTab: true
                                keyNavigationEnabled: false
                                // With a short list the wheel scrolls the page;
                                // larger sets keep their own virtualized list scroll.
                                interactive: rentalsModel.count > 4
                                Keys.onPressed: (event) => window.handleRentalArrow(event)
                                model: primarySqliteWorkspace && !rentalsModel.snapshotAvailable ? null : rentalsModel
                                Accessible.role: Accessible.List
                                Accessible.name: "Rental records"
                                ScrollBar.vertical: ScrollBar {}
                                delegate: Button {
                                    id: rentalRow
                                    objectName: "rentalRow"
                                    required property int index
                                    required property string rentalId
                                    required property string vehicleId
                                    required property string status
                                    required property string dueState
                                    required property real total
                                    required property string totalText
                                    width: rentalList.width
                                    height: 56
                                    leftPadding: 10
                                    rightPadding: 10
                                    topPadding: 6
                                    bottomPadding: 6
                                    // The ListView is the single keyboard Tab stop; arrow keys
                                    // select records and rows remain pointer-clickable.
                                    activeFocusOnTab: false
                                    hoverEnabled: true
                                    // Include all the visible record context and selection
                                    // in one spoken name; never expose customer PII here.
                                    Accessible.name: (rentalRow.rentalId === rentalsModel.selectedRentalId
                                                      ? "Selected rental " : "Rental ") +
                                                     rentalId + ", " + status +
                                                     ", vehicle " + vehicleId +
                                                     ", " + window.dueStateLabel(dueState) +
                                                     ", total R " + totalText
                                    onClicked: rentalsModel.selectById(rentalId)
                                    background: FocusFrame {
                                        hovered: rentalRow.hovered
                                        objectName: "rentalRowFocus"
                                        cobaltStyle: true
                                        cornerRadius: 4
                                        idleSurface: designTokens.surface
                                        keyboardFocused: rentalRow.activeFocus ||
                                                         (rentalList.activeFocus &&
                                                          rentalList.currentIndex === index)
                                        selected: rentalRow.rentalId === rentalsModel.selectedRentalId
                                        Rectangle {
                                            objectName: "rentalSelectedRail"
                                            visible: rentalRow.rentalId === rentalsModel.selectedRentalId
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: 3
                                            radius: 2
                                            color: designTokens.cobaltAccent
                                        }
                                    }
                                    contentItem: RowLayout {
                                        spacing: 12
                                        Label {
                                            objectName: "rentalCellId"
                                            text: rentalRow.rentalId
                                            color: designTokens.cobaltInk; font.bold: true
                                            Layout.preferredWidth: 74
                                            Layout.minimumWidth: 74
                                            Layout.maximumWidth: 74
                                        }
                                        ColumnLayout {
                                            objectName: "rentalCellVehicle"
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 80
                                            spacing: 0
                                            Label {
                                                text: fleet.vehicleNames[rentalRow.vehicleId] ||
                                                      ("Vehicle " + rentalRow.vehicleId)
                                                color: designTokens.cobaltInk
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Label {
                                                text: rentalRow.vehicleId
                                                color: designTokens.secondaryText
                                                font.pixelSize: 10
                                                Layout.fillWidth: true
                                            }
                                        }
                                        RentalStatusLabel {
                                             objectName: "rentalStatusPill"
                                             statusValue: rentalRow.status
                                             Layout.preferredWidth: 100
                                             Layout.minimumWidth: 100
                                             Layout.maximumWidth: 100
                                        }
                                        Label {
                                            objectName: "rentalDueLabel" + rentalRow.rentalId
                                            text: window.dueStateLabel(rentalRow.dueState)
                                            color: rentalRow.dueState === "Overdue" ||
                                                   rentalRow.dueState === "DueToday"
                                                ? designTokens.cobaltWarning : ink
                                            font.bold: rentalRow.dueState === "Overdue"
                                            Layout.preferredWidth: 106
                                            Layout.minimumWidth: 106
                                            Layout.maximumWidth: 106
                                            elide: Text.ElideRight
                                            Accessible.name: "Return due: " + text
                                        }
                                        Label {
                                            objectName: "rentalCellValue"
                                            text: window.exactMoney(rentalRow.totalText)
                                            color: designTokens.cobaltInk; font.bold: true
                                            Layout.preferredWidth: 112
                                            Layout.minimumWidth: 112
                                            Layout.maximumWidth: 112
                                            horizontalAlignment: Text.AlignRight
                                            elide: Text.ElideLeft
                                        }
                                    }
                                }
                            }

                                ColumnLayout {
                                    objectName: "rentalEmptyState"
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width - 32, 420)
                                    spacing: 10
                                    visible: rentalsModel.count === 0
                                    Label {
                                        objectName: "rentalEmptyMessage"
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 14
                                        text: rentalsModel.statusFilter === "All" ?
                                              "No rentals yet. Use New rental to create the first contract." :
                                              rentalsModel.statusFilter === "Overdue" ?
                                               "No overdue active rentals. Show all rentals to see other contracts." :
                                               rentalsModel.statusFilter === "DueToday" ?
                                               "No active rentals due today. Show all rentals to see other contracts." :
                                               "No " + rentalsModel.statusFilter + " rental records in this view. Show all rentals to see other contracts."
                                        Accessible.name: text
                                    }
                                    Button {
                                        id: rentalEmptyReset
                                        objectName: "rentalEmptyReset"
                                        Keys.onPressed: (event) => {
                                            if (window.activateFocusedButton(event,rentalEmptyReset))
                                                return
                                            if (event.modifiers === Qt.NoModifier &&
                                                    event.key === Qt.Key_Up &&
                                                    window.focusEnabled(rentalLookupField))
                                                event.accepted = true
                                        }
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "Show all rentals"
                                        visible: rentalsModel.statusFilter !== "All"
                                        enabled: rentalsModel.count === 0
                                        activeFocusOnTab: true
                                        Layout.minimumHeight: 44
                                        Accessible.name: "Show all rental records"
                                        Accessible.description: "Clear only the current rental list filter. No records are changed."
                                        onClicked: rentalsModel.statusFilter = "All"
                                    }
                                }
                            }
                            RowLayout {
                                id: rentalSelectionRow
                                objectName: "rentalSelectionRow"
                                Layout.fillWidth: true
                                Label {
                                    objectName: "rentalSelectionText"
                                    text: rentalsModel.selectedRentalId === "" ?
                                          "No rental selected" :
                                          "Selected rental: " + rentalsModel.selectedRentalId
                                    color: designTokens.cobaltInk; font.pixelSize: 12
                                    Accessible.name: text
                                    Layout.fillWidth: true
                                }
                            }
                            // This transparent allocation retains the UX-S1 page
                            // scrolling reach without drawing an empty white card.
                            Item {
                                visible: rentalRecordsPanel.sparseRegister
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                            }
                        }
                    }
                        }
                    Rectangle {
                        objectName: "rentalActionPanel"
                        // Content-sized inspector stays top-aligned beside filters.
                        // Stretching it to the register column used to distribute
                        // spare vertical space and clip destructive actions at 720px.
                        Layout.alignment: Qt.AlignTop
                        Layout.fillHeight: false
                        Layout.preferredHeight: rentalActionContent.implicitHeight + 28
                        // Register-first workspace: about 69% list and 31% contract actions.
                        Layout.minimumWidth: 288
                        Layout.fillWidth: rentalsPageScroll.narrowRentals
                        Layout.preferredWidth: rentalsPageScroll.narrowRentals
                            ? rentalPageContent.width : Math.max(288,
                            (rentalPageContent.width - 12) * 0.31)
                        Layout.maximumWidth: Layout.preferredWidth
                        implicitHeight: rentalActionContent.implicitHeight + 28
                        radius: 10
                        color: designTokens.surface
                        border.color: designTokens.cobaltBorder
                        border.width: 1
                        ColumnLayout {
                            id: rentalActionContent
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 5
                            Rectangle {
                                id: rentalInspectorHero
                                objectName: "rentalInspectorHero"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 136
                                radius: 10
                                color: designTokens.grandTourNavy
                                 clip: true
                                 // R2 evergreen selected header; factual details
                                 // and guarded actions below remain on white.
                                readonly property string selectedVehicleId:
                                    rentalsModel.selectedContract.vehicleId || ""
                                Image {
                                    id: rentalInspectorPhoto
                                    objectName: "rentalInspectorPhoto"
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    width: 112
                                    height: 94
                                    clip: true
                                    source: rentalInspectorHero.selectedVehicleId !== "" &&
                                            fleetPhotos.revision >= 0 &&
                                            fleetPhotos.hasPhoto(rentalInspectorHero.selectedVehicleId)
                                        ? "image://fleetphotos/" +
                                          rentalInspectorHero.selectedVehicleId +
                                          "?v=" + fleetPhotos.revision : ""
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectFit
                                    visible: status === Image.Ready && source !== ""
                                    Accessible.ignored: true
                                }
                                Rectangle {
                                    id: rentalInspectorPhotoShade
                                    objectName: "rentalInspectorPhotoShade"
                                    anchors.fill: rentalInspectorPhoto
                                    color: "transparent"
                                    visible: rentalInspectorPhoto.visible
                                    Accessible.ignored: true
                                }
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.topMargin: 10
                                    anchors.rightMargin: rentalInspectorPhoto.visible ? 134 : 12
                                    anchors.bottomMargin: 25
                                    spacing: 2
                                    Label {
                                        text: "SELECTED CONTRACT"
                                        color: designTokens.shellMuted
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                    Label {
                                        objectName: "rentalInspectorId"
                                        text: rentalsModel.selectedContract.rentalId || "Select a contract"
                                        color: "#FFFFFF"
                                        font.pixelSize: rentalsModel.selectedContract.rentalId ? 30 : 22
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    RentalStatusLabel {
                                        objectName: "rentalInspectorStatus"
                                        visible: rentalsModel.selectedContract.status !== undefined
                                        statusValue: rentalsModel.selectedContract.status || ""
                                    }
                                    Label {
                                        objectName: "rentalInspectorVehicle"
                                        text: rentalsModel.selectedContract.vehicleId !== undefined
                                            ? ((fleet.vehicleNames[rentalsModel.selectedContract.vehicleId] ||
                                               ("Vehicle " + rentalsModel.selectedContract.vehicleId)) +
                                               " · " + rentalsModel.selectedContract.vehicleId)
                                            : "Select a contract from the register"
                                        color: designTokens.shellMuted
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                Label {
                                    objectName: "rentalInspectorPhotoDisclosure"
                                    text: "MODEL REFERENCE · NOT ACTUAL RENTAL UNIT"
                                    visible: rentalInspectorPhoto.visible
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 10
                                    color: designTokens.shellMuted
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                }
                            }
                            Label {
                                objectName: "rentalInspectorDate"
                                text: rentalsModel.selectedContract.expectedReturnDate !== undefined
                                    ? "Expected return · " +
                                      rentalsModel.selectedContract.expectedReturnDate
                                    : "No rental selected"
                                color: designTokens.cobaltMuted
                                font.pixelSize: 11
                                Layout.fillWidth: true
                            }
                            Label {
                                objectName: "rentalInspectorDueState"
                                visible: rentalsModel.selectedContract.dueState !== undefined
                                text: rentalsModel.selectedContract.dueState !== undefined
                                    ? window.dueStateLabel(rentalsModel.selectedContract.dueState)
                                    : ""
                                color: rentalsModel.selectedContract.dueState === "Overdue" ||
                                       rentalsModel.selectedContract.dueState === "DueToday"
                                    ? designTokens.cobaltWarning : ink
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                                Accessible.name: text
                            }
                            Label {
                                objectName: "rentalInspectorValue"
                                text: rentalsModel.selectedContract.total !== undefined
                                    ? "Booked value · " +
                                      window.exactMoney(rentalsModel.amountText(rentalsModel.selectedContract.rentalId,false))
                                    : "Contract values are not payments"
                                color: designTokens.cobaltInk
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            Label {
                                text: "CONTRACT ACTIONS"
                                color: designTokens.cobaltInk
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
Button {
                                    id: showContractDetailsButton
                                    objectName: "rentalDetailsButton"
                                    text: "View contract details"
                                    Layout.fillWidth: true
                                    Layout.minimumHeight: 44
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: !showContractDetailsButton.enabled
                                            ? designTokens.cobaltDisabled
                                            : showContractDetailsButton.hovered
                                              ? designTokens.cobaltSelection : designTokens.canvas
                                        border.width: showContractDetailsButton.activeFocus
                                                      ? designTokens.focusWidth : 1
                                        border.color: showContractDetailsButton.activeFocus
                                                      ? navy : designTokens.cobaltBorder
                                    }
                                    contentItem: Text {
                                        text: showContractDetailsButton.text
                                        color: showContractDetailsButton.enabled
                                            ? navy : designTokens.cobaltMuted
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    enabled: rentalsModel.selectedContract.rentalId !== undefined
                                    Accessible.name: "View selected rental contract details"
                                    Accessible.description: "Read-only dates, status, duration and booked amount. No customer contact."
                                    onClicked: window.openSelectedRentalDetails(false)
                                    Keys.onPressed: (event) => {
                                        if (window.activateFocusedButton(event,showContractDetailsButton))
                                            return
                                        if (event.modifiers === Qt.NoModifier &&
                                                event.key === Qt.Key_Up &&
                                                window.enterRentalRecords())
                                            event.accepted = true
                                    }
                                }
                        Button {
                            id: returnSelectedButton
                            objectName: "rentalReturnButton"
                            text: "Return selected rental"
                            activeFocusOnTab: true
                            hoverEnabled: true
                            Layout.minimumHeight: 44
                            Layout.fillWidth: true
                            background: Rectangle {
                                radius: 6
                                color: !returnSelectedButton.enabled ? designTokens.cobaltDisabled :
                                       returnSelectedButton.down ? designTokens.cobaltPressed :
                                       returnSelectedButton.hovered ? designTokens.cobaltHover : designTokens.cobaltAccent
                                border.color: returnSelectedButton.activeFocus ? designTokens.cobaltInk : designTokens.cobaltAccent
                                border.width: returnSelectedButton.activeFocus ? designTokens.focusWidth : 0
                            }
                            contentItem: Text {
                                text: returnSelectedButton.text
                                color: returnSelectedButton.enabled ? "#FFFFFF" : designTokens.cobaltMuted
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastRentalActionFocus = 1
                            }
                            Keys.onPressed: (event) => window.rentalActionKey(event,1)
                            enabled: rentalActions.canReturnSelected
                            Accessible.name: "Return the selected active rental"
                            onClicked: {
                                returnConfirmation.targetId = rentalsModel.selectedRentalId
                                returnConfirmation.reviewInvalidated = false
                                returnConfirmation.reviewInvalidationReason = ""
                                returnConfirmation.open()
                            }
                        }
                        // Secondary record-management actions share one row.
                        // They keep their original independent C++ guards,
                        // confirmations and keyboard focus handlers.
                        RowLayout {
                            objectName: "rentalRecordManagementRow"
                            Layout.fillWidth: true
                            spacing: 8
                        Button {
                            id: archiveActionButton
                            objectName: "rentalArchiveButton"
                            text: "Archive returned"
                            activeFocusOnTab: true
                            hoverEnabled: true
                            Layout.minimumHeight: 44
                            Layout.fillWidth: true
                            background: Rectangle {
                                radius: 6
                                color: !archiveActionButton.enabled ? designTokens.cobaltDisabled :
                                       archiveActionButton.hovered ? designTokens.cobaltSelection : designTokens.surface
                                border.color: archiveActionButton.activeFocus ? navy : designTokens.cobaltBorder
                                border.width: archiveActionButton.activeFocus ? designTokens.focusWidth : 1
                            }
                            contentItem: Text {
                                text: archiveActionButton.text
                                color: archiveActionButton.enabled ? navy : designTokens.cobaltMuted
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastRentalActionFocus = 2
                            }
                            Keys.onPressed: (event) => window.rentalActionKey(event,2)
                            enabled: archiveActions.canArchiveSelected
                            Accessible.name: "Archive selected returned rental"
                            onClicked: {
                                archiveConfirmation.targetId = rentalsModel.selectedRentalId
                                archiveConfirmation.reviewInvalidated = false
                                archiveConfirmation.reviewInvalidationReason = ""
                                archiveConfirmation.open()
                            }
                        }
                        DangerButton {
                            id: deleteArchivedButton
                            objectName: "rentalDeleteArchivedButton"
                            text: "Delete archived"
                            activeFocusOnTab: true
                            Layout.fillWidth: true
                            Layout.minimumHeight: 44
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastRentalActionFocus = 3
                            }
                            Keys.onPressed: (event) => window.rentalActionKey(event,3)
                            enabled: archivedDelete.canDeleteSelected
                            Accessible.name: "Permanently delete selected archived rental"
                            Accessible.description: archivedDelete.canDeleteSelected
                                ? "Requires exact DELETE rental ID confirmation"
                                : "Select an archived rental to enable permanent deletion"
                            onClicked: {
                                archivedDelete.clearMessage()
                                archivedDeleteDialog.targetId = rentalsModel.selectedRentalId
                                archivedDeleteDialog.open()
                            }
                        }
                        } // rentalRecordManagementRow
                        DomainMessage {
                            objectName: "rentalReturnMessage"
                            visible: text !== ""
                            text: rentalActions.lastReturnMessage
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        AccessibleTextField {
                            id: returnLookupField
                                    cobaltStyle: true
                            objectName: "returnLookupField"
                            fieldPurpose: "Find active rental to return by rental ID or vehicle ID"
                            placeholderText: "Rental ID or vehicle ID"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 100
                            onTextEdited: {
                                // Editing a new target must never leave the
                                // previous contract eligible for confirmation.
                                rentalsModel.clearSelection()
                                window.returnLookupFeedback = ""
                            }
                            onAccepted: window.findActiveReturn()
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastRentalReturnFocus = 0
                            }
                            Keys.onPressed: (event) => {
                                if (event.modifiers !== Qt.NoModifier ||
                                        inputMethodComposing) return
                                if (event.key === Qt.Key_Up &&
                                        window.focusRentalAction())
                                    event.accepted = true
                                else if (event.key === Qt.Key_Down &&
                                         window.focusRentalStatus())
                                    event.accepted = true
                            }
                        }
                        Button {
                            id: returnLookupButton
                            objectName: "returnLookupButton"
                            text: "Locate return"
                            activeFocusOnTab: true
                            onActiveFocusChanged: {
                                if (activeFocus) window.lastRentalReturnFocus = 1
                            }
                            Keys.onPressed: (event) => {
                                if (window.activateFocusedButton(event,returnLookupButton))
                                    return
                                if (event.modifiers !== Qt.NoModifier) return
                                if (event.key === Qt.Key_Left)
                                    window.focusEnabled(returnLookupField)
                                else if (event.key === Qt.Key_Up)
                                    window.focusRentalAction()
                                else if (event.key === Qt.Key_Down)
                                    window.focusRentalStatus()
                                else return
                                event.accepted = true
                            }
                            Layout.minimumHeight: 44
                            Layout.preferredWidth: 108
                            Accessible.name: "Locate active rental for return"
                            Accessible.description: "Select only. Opens no confirmation and writes nothing."
                            onClicked: window.findActiveReturn()
                        }
                        Label {
                            objectName: "returnLookupFeedback"
                            Layout.fillWidth: true
                            text: window.returnLookupFeedback
                            color: designTokens.cobaltMuted
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            Accessible.name: text
                        }
                    }
                        }
                    }
                    }
                    Dialog {
                        id: contractDetailsDialog
                        objectName: "rentalContractDetailsDialog"
                        // Keep the semantic title for assistive technology, but suppress
                        // Qt's default small title bar. The approved contract card already
                        // provides its own prominent RENTAL CONTRACT heading.
                        title: "Rental contract"
                        header: Item {
                            objectName: "rentalContractSuppressedDefaultHeader"
                            implicitHeight: 0
                            visible: false
                        }
                        width: Math.min(600, window.width - 48)
                        height: Math.min(650, window.height - 64)
                        parent: Overlay.overlay
                        anchors.centerIn: Overlay.overlay
                        modal: true
                        focus: true
                        padding: window.width < 1100 ? 16 : 24
                        closePolicy: Popup.CloseOnEscape
                        standardButtons: Dialog.NoButton
                        onOpened: Qt.callLater(function() {
                            if (contractDetailsDialog.visible)
                                detailsCloseButton.forceActiveFocus(Qt.TabFocusReason)
                        })
                        onClosed: {
                            window.contractDetailsOpenedId = ""
                            Qt.callLater(function() {
                                if (window.workspace !== 2) return
                                if (window.contractDetailsFromRow && rentalList.visible)
                                    rentalList.forceActiveFocus(Qt.TabFocusReason)
                                else if (showContractDetailsButton.visible &&
                                         showContractDetailsButton.enabled)
                                    showContractDetailsButton.forceActiveFocus(Qt.TabFocusReason)
                                else if (rentalList.visible)
                                    rentalList.forceActiveFocus(Qt.TabFocusReason)
                            })
                        }
                        background: Rectangle {
                            color: designTokens.surface
                            radius: 10
                            border.width: 1
                            border.color: designTokens.cobaltBorder
                        }
                        contentItem: ColumnLayout {
                            spacing: 12
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                spacing: 14
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Label {
                                        text: "RENTAL CONTRACT"
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 12
                                        font.bold: true
                                        Accessible.name: text
                                    }
                                    Label {
                                        objectName: "rentalDetailIdentity"
                                        text: rentalsModel.selectedContract.rentalId || "No contract"
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 26
                                        font.bold: true
                                        Accessible.name: "Rental ID: " + text
                                    }
                                    Label {
                                        objectName: "rentalDetailVehicle"
                                        text: "Vehicle " +
                                              (rentalsModel.selectedContract.vehicleId || "not selected")
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 14
                                        Accessible.name: text
                                    }
                                }
                                ColumnLayout {
                                    spacing: 5
                                    Layout.alignment: Qt.AlignTop
                                    Rectangle {
                                        Layout.alignment: Qt.AlignRight
                                        implicitWidth: Math.max(92, rentalDetailStatus.implicitWidth + 22)
                                        implicitHeight: 30
                                        radius: 15
                                        color: rentalsModel.selectedContract.status === "Active" ? mint : ice
                                        Label {
                                            id: rentalDetailStatus
                                            objectName: "rentalDetailStatus"
                                            anchors.centerIn: parent
                                            text: rentalsModel.selectedContract.status || "Unavailable"
                                            color: text === "Active" ? teal : navy
                                            font.pixelSize: 12
                                            font.bold: true
                                            Accessible.name: "Rental status: " + text
                                        }
                                    }
                                    Rectangle {
                                        objectName: "rentalDetailDueChip"
                                        visible: rentalsModel.selectedContract.dueState === "Overdue" ||
                                                 rentalsModel.selectedContract.dueState === "DueToday"
                                        Layout.alignment: Qt.AlignRight
                                        implicitWidth: Math.max(92, dueChipText.implicitWidth + 22)
                                        implicitHeight: 28
                                        radius: 10
                                        color: designTokens.warningSurface
                                        Label {
                                            id: dueChipText
                                            anchors.centerIn: parent
                                            text: window.dueStateLabel(rentalsModel.selectedContract.dueState)
                                            color: designTokens.cobaltWarning
                                            font.bold: true
                                            font.pixelSize: 12
                                            Accessible.name: "Return timing: " + text
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: designTokens.cobaltBorder
                            }
                            GridLayout {
                                objectName: "rentalDetailGrid"
                                Layout.fillWidth: true
                                columns: width < 460 ? 1 : 2
                                columnSpacing: 12
                                rowSpacing: 12
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 76
                                    color: designTokens.canvas
                                    radius: 10
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 4
                                        Label { text: "Rental duration"; color: designTokens.cobaltMuted; font.pixelSize: 12 }
                                        Label {
                                            objectName: "rentalDetailDuration"
                                            text: String(rentalsModel.selectedContract.days || 0) + " days"
                                            color: designTokens.cobaltInk; font.bold: true; font.pixelSize: 16
                                            Accessible.name: "Rental duration: " + text
                                        }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 76
                                    color: designTokens.canvas
                                    radius: 10
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 4
                                        Label { text: "Daily rate"; color: designTokens.cobaltMuted; font.pixelSize: 12 }
                                        Label {
                                            objectName: "rentalDetailRate"
                                            text: window.exactMoney(rentalsModel.amountText(rentalsModel.selectedContract.rentalId,true))
                                            color: designTokens.cobaltInk; font.bold: true; font.pixelSize: 16
                                            Accessible.name: "Daily rate: " + text
                                        }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 76
                                    color: designTokens.canvas
                                    radius: 10
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 4
                                        Label { text: "Start date"; color: designTokens.cobaltMuted; font.pixelSize: 12 }
                                        Label {
                                            objectName: "rentalDetailStart"
                                            text: rentalsModel.selectedContract.startDate || "Not recorded"
                                            color: designTokens.cobaltInk; font.pixelSize: 16
                                            Accessible.name: "Start date: " + text
                                        }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 76
                                    color: designTokens.canvas
                                    radius: 10
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 4
                                        Label { text: "Expected return"; color: designTokens.cobaltMuted; font.pixelSize: 12 }
                                        Label {
                                            objectName: "rentalDetailExpected"
                                            text: rentalsModel.selectedContract.expectedReturnDate || "Not recorded"
                                            color: designTokens.cobaltInk; font.pixelSize: 16
                                            Accessible.name: "Expected return: " + text
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 68
                                color: designTokens.canvas
                                radius: 10
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 3
                                    Label { text: "Actual return"; color: designTokens.cobaltMuted; font.pixelSize: 12 }
                                    Label {
                                        objectName: "rentalDetailActual"
                                        text: rentalsModel.selectedContract.actualReturnDate || "Not returned"
                                        color: designTokens.cobaltInk; font.pixelSize: 16
                                        Accessible.name: "Actual return: " + text
                                    }
                                }
                            }
                            Rectangle {
                                objectName: "rentalDetailTotalPanel"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 110
                                color: designTokens.cobaltSuccessSoft
                                radius: 10
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 3
                                    Label {
                                        text: "BOOKED CONTRACT TOTAL"
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 12
                                        font.bold: true
                                    }
                                    Label {
                                        objectName: "rentalDetailTotal"
                                        text: window.exactMoney(rentalsModel.amountText(rentalsModel.selectedContract.rentalId,false))
                                        color: designTokens.cobaltInk
                                        font.pixelSize: 26
                                        font.bold: true
                                        Accessible.name: "Booked contract total: " + text
                                    }
                                    Label {
                                        text: "Booked value, not a payment receipt"
                                        color: designTokens.cobaltMuted
                                        font.pixelSize: 12
                                        Accessible.name: text
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                Label {
                                    Layout.fillWidth: true
                                    text: "Read-only verified rental summary"
                                    color: designTokens.cobaltMuted
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                    Accessible.name: text
                                }
                                Button {
                                    id: detailsCloseButton
                                    objectName: "rentalDetailsClose"
                                    text: "Close"
                                    Layout.minimumHeight: 44
                                    activeFocusOnTab: true
                                    hoverEnabled: true
                                    background: Rectangle {
                                        radius: 6
                                        color: detailsCloseButton.hovered
                                               ? designTokens.cobaltSelection : ice
                                        border.width: detailsCloseButton.activeFocus ? 3 : 1
                                        border.color: detailsCloseButton.activeFocus ? navy :
                                                      designTokens.cobaltBorder
                                    }
                                    Accessible.name: "Close rental contract details"
                                    onClicked: contractDetailsDialog.close()
                                }
                            }
                        }
                    }
                    }
                }
                // Slot 4 loads ONLY for the explicit fictional-only SQL
                // mode. The three legacy workspaces retain their exact data
                // services, operational commands and default indices.
                Loader {
                    id: p7SqlLabLoader
                    objectName: "p7SqlLabLoader"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: p7SqlLabEnabled
                    sourceComponent: Component { P7FictionalSqlLab {} }
                }
            }
        }
    }
}
