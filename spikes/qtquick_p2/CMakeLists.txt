# Real Qt Quick proof, opt-in only. This does not replace the Qt Widgets target.
find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Network Qml Quick QuickControls2 QuickDialogs2 Test Sql)
set(RIM_DESKTOP_VERSION "2.1.0" CACHE STRING "Windows desktop release version")
if(NOT RIM_DESKTOP_VERSION MATCHES "^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)$")
    message(FATAL_ERROR "RIM_DESKTOP_VERSION must be major.minor.patch")
endif()
configure_file(connected_version.h.in connected_version.h @ONLY)
qt_add_executable(rental_studio_qtquick_spike main.cpp
    connected_client.h connected_client.cpp
    connected_workspace.h connected_workspace.cpp
    fleet_presentation.h
    reservation_controller.h
    operations_controller.h
    report_controller.h
    launch_options.h launch_options.cpp
    portfolio_walkthrough.h portfolio_walkthrough.cpp
    process_test_harness.h process_test_harness.cpp
    native_smoke.h native_preflight_tests.cpp native_ui_smoke.cpp
    reject_write_storage.h
    workspace_bindings.h workspace_bindings.cpp
    runtime_probe.h runtime_probe.cpp
    p5_synthetic_session.h p5_synthetic_session.cpp
    motion_policy.h motion_policy.cpp
    fleet_add_controller.h fleet_add_controller.cpp
    fleet_photo_store.h fleet_photo_store.cpp
    fleet_remove_controller.h fleet_remove_controller.cpp
    p6_archived_delete_controller.h p6_archived_delete_controller.cpp
    ${PROJECT_SOURCE_DIR}/src/application/fleet_read_service.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_read_service.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_list_model.h
    ${PROJECT_SOURCE_DIR}/src/application/rental_list_model.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_quote_service.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_confirm_service.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_return_controller.h
    ${PROJECT_SOURCE_DIR}/src/application/rental_return_controller.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_booking_controller.h
    ${PROJECT_SOURCE_DIR}/src/application/rental_booking_controller.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_archive_controller.h
    ${PROJECT_SOURCE_DIR}/src/application/rental_archive_controller.cpp
    ${PROJECT_SOURCE_DIR}/src/application/rental_admin_commands.cpp)
target_link_libraries(rental_studio_qtquick_spike
    PRIVATE Qt6::Core Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::QuickDialogs2 Qt6::Test Qt6::Sql)
target_include_directories(rental_studio_qtquick_spike PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
if(WIN32)
    enable_language(RC)
    if(MINGW)
        include("${CMAKE_CURRENT_SOURCE_DIR}/WindowsBrandIcon.cmake")
        rim_add_mingw_brand_icon(rental_studio_qtquick_spike)
    else()
        target_sources(rental_studio_qtquick_spike PRIVATE WindowsBrandIcon.rc)
        target_include_directories(rental_studio_qtquick_spike PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/assets/brand")
        set_property(SOURCE WindowsBrandIcon.rc APPEND PROPERTY OBJECT_DEPENDS
            "${CMAKE_CURRENT_SOURCE_DIR}/assets/brand/RENTinMOTION-dark.ico")
    endif()
    target_link_libraries(rental_studio_qtquick_spike PRIVATE user32)
endif()
# The three original fixture images are part of approved_model_references below.
# Do not register the same physical file with two BASE values: Qt's source
# resource-alias property can retain the first group's relative path.
# R2 deliberate Inter-vs-system typography trial (OFF in normal offline builds).
# CI opts in to fetch verified pinned official bytes and bundle the TTF locally.
option(BUILD_R2_INTER_FONT_TRIAL "Embed an opt-in source-verified Inter variable font for Qt screenshot comparison" OFF)
if(BUILD_R2_INTER_FONT_TRIAL)
    find_package(Python3 COMPONENTS Interpreter REQUIRED)
    set(R2_INTER_BUILD_DIR "${CMAKE_CURRENT_BINARY_DIR}/r2_inter_font")
    set(R2_INTER_FILE "${R2_INTER_BUILD_DIR}/InterVariable.ttf")
    execute_process(
        COMMAND "${Python3_EXECUTABLE}" "${PROJECT_SOURCE_DIR}/tools/fetch_r2_inter_trial.py"
                --output "${R2_INTER_FILE}"
        RESULT_VARIABLE R2_INTER_FETCH_RESULT
        OUTPUT_VARIABLE R2_INTER_FETCH_OUT
        ERROR_VARIABLE R2_INTER_FETCH_ERR
    )
    if(NOT R2_INTER_FETCH_RESULT EQUAL 0 OR NOT EXISTS "${R2_INTER_FILE}")
        message(FATAL_ERROR "Inter pilot font source verification failed: ${R2_INTER_FETCH_OUT} ${R2_INTER_FETCH_ERR}")
    endif()
    message(STATUS "${R2_INTER_FETCH_OUT}")
    qt_add_resources(rental_studio_qtquick_spike "r2_inter_font_trial"
        PREFIX "/r2-fonts"
        BASE "${R2_INTER_BUILD_DIR}"
        FILES "${R2_INTER_FILE}")
    qt_add_resources(rental_studio_qtquick_spike "r2_inter_font_license"
        PREFIX "/r2-font-notices"
        BASE "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_fonts"
        FILES "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_fonts/INTER_OFL.txt")
    target_compile_definitions(rental_studio_qtquick_spike PRIVATE RENTAL_STUDIO_R2_INTER_TRIAL=1)
endif()
# R2 licensed, offline local SVG icon resources.
set(R2_ICON_NAMES layout-grid car-front clipboard-list plus layers key-round database circle-check chevron-right x)
set(R2_ICON_ASSETS)
foreach(R2_TONE inverse active emerald)
    foreach(R2_NAME IN LISTS R2_ICON_NAMES)
        list(APPEND R2_ICON_ASSETS "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_icons/${R2_TONE}/${R2_NAME}.svg")
    endforeach()
endforeach()
set(RIM_NAV_ICONS chart-no-axes-combined users-round circle-user-round shield-check)
foreach(RIM_ICON IN LISTS RIM_NAV_ICONS)
    list(APPEND R2_ICON_ASSETS "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_icons/inverse/${RIM_ICON}.svg")
endforeach()
foreach(RIM_ICON IN ITEMS car-front clipboard-list circle-check activity calendar-clock calendar-x-2 receipt-text timer circle-user-round shield-check log-out)
    list(APPEND R2_ICON_ASSETS "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_icons/graphite/${RIM_ICON}.svg")
endforeach()
qt_add_resources(rental_studio_qtquick_spike "r2_lucide_icons"
    PREFIX "/r2-icons"
    BASE "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_icons"
    FILES ${R2_ICON_ASSETS} "${CMAKE_CURRENT_SOURCE_DIR}/assets/r2_icons/LICENSE-LUCIDE.txt")
find_package(Qt6 6.5 COMPONENTS Svg QUIET)
if(TARGET Qt6::Svg)
    target_link_libraries(rental_studio_qtquick_spike PRIVATE Qt6::Svg)
endif()
# Production brand vectors supplied for the experimental Qt Quick candidate.
set(RIM_BRAND_ASSETS "${CMAKE_CURRENT_SOURCE_DIR}/assets/brand")
qt_add_resources(rental_studio_qtquick_spike "rim_brand"
    PREFIX "/rim-brand"
    BASE "${RIM_BRAND_ASSETS}"
    FILES
        "${RIM_BRAND_ASSETS}/stacked-sidebar.svg"
        "${RIM_BRAND_ASSETS}/lockup-sidebar.svg"
        "${RIM_BRAND_ASSETS}/header-signature.svg"
        "${RIM_BRAND_ASSETS}/sidebar-signature.svg"
        "${RIM_BRAND_ASSETS}/symbol-dark.svg"
        "${RIM_BRAND_ASSETS}/app-icon-dark.svg")
# R0 portfolio: embedded fingerprint-guarded demo and optional local CC0 photos.
qt_add_resources(rental_studio_qtquick_spike "portfolio_seed"
    PREFIX "/portfolio-demo"
    BASE "${PROJECT_SOURCE_DIR}/portfolio"
    FILES
        "${PROJECT_SOURCE_DIR}/portfolio/vehicles.txt"
        "${PROJECT_SOURCE_DIR}/portfolio/photo_map.tsv")
# Use exactly the reviewed 70 model references and existing D2 credits in
# the production portfolio, rather than the superseded partial acquisition maps.
file(STRINGS "${PROJECT_SOURCE_DIR}/docs/design/VEHICLE_IMAGE_COVERAGE.tsv" APPROVED_COVERAGE)
list(REMOVE_AT APPROVED_COVERAGE 0)
set(APPROVED_REFERENCE_FILES)
foreach(ROW IN LISTS APPROVED_COVERAGE)
    string(REPLACE "\t" ";" FIELDS "${ROW}")
    list(LENGTH FIELDS FIELD_COUNT)
    if(NOT FIELD_COUNT EQUAL 7)
        message(FATAL_ERROR "Invalid approved model coverage row")
    endif()
    list(GET FIELDS 5 REL)
    if(NOT REL MATCHES "^(assets/(portfolio/)?[a-z0-9_]+[.]jpg|catalogue_acquisition/batch0[1-9]/images/[a-z0-9_]+[.]jpg)$")
        message(FATAL_ERROR "Invalid approved model reference path: ${REL}")
    endif()
    if(NOT EXISTS "${PROJECT_SOURCE_DIR}/${REL}")
        message(FATAL_ERROR "Missing approved model reference: ${REL}")
    endif()
    list(APPEND APPROVED_REFERENCE_FILES "${PROJECT_SOURCE_DIR}/${REL}")
endforeach()
list(REMOVE_DUPLICATES APPROVED_REFERENCE_FILES)
list(LENGTH APPROVED_REFERENCE_FILES APPROVED_REFERENCE_COUNT)
if(NOT APPROVED_REFERENCE_COUNT EQUAL 70)
    message(FATAL_ERROR "Expected 70 approved model references")
endif()
qt_add_resources(rental_studio_qtquick_spike "approved_model_references"
    PREFIX "/approved-references"
    BASE "${PROJECT_SOURCE_DIR}"
    FILES ${APPROVED_REFERENCE_FILES}
        "${PROJECT_SOURCE_DIR}/docs/design/VEHICLE_IMAGE_COVERAGE.tsv"
        "${PROJECT_SOURCE_DIR}/spikes/cobalt_d2/catalogue.json")
qt_add_resources(rental_studio_qtquick_spike e2_primary_seed
    PREFIX "/e2seed"
    BASE "${PROJECT_SOURCE_DIR}"
    FILES "${PROJECT_SOURCE_DIR}/demo/rentals.txt")
# Explicit fictional-only integration into this REAL Qt Quick executable.
# NOT the default workspace, not commercial storage and not a Widgets change.
if(BUILD_P7_SQLITE_SANDBOX)
    find_package(Qt6 6.5 REQUIRED COMPONENTS Sql)
    target_link_libraries(rental_studio_qtquick_spike PRIVATE Qt6::Sql)
    target_compile_definitions(rental_studio_qtquick_spike PRIVATE RENTAL_STUDIO_P7_SQL_LAB=1)
    target_sources(rental_studio_qtquick_spike PRIVATE
        ${PROJECT_SOURCE_DIR}/src/application/p7_sandbox/sqlite_repository.h
        ${PROJECT_SOURCE_DIR}/src/application/p7_sandbox/sqlite_read_projection.h
        ${PROJECT_SOURCE_DIR}/src/application/p7_sandbox/fictional_fleet_snapshot.h
        ${PROJECT_SOURCE_DIR}/src/application/p7_sandbox/fictional_operations_snapshot.h
        ${PROJECT_SOURCE_DIR}/src/application/p7_sandbox/repository_preview_controller.h)
endif()
# Compile the SHA-256 of the exact fictional fixtures into the executable.
# Neither a portable kit nor Qt Creator may ingest arbitrary operational records.
file(SHA256 "${PROJECT_SOURCE_DIR}/demo/vehicles.txt" P2_VEHICLES_SHA256)
file(SHA256 "${PROJECT_SOURCE_DIR}/demo/rentals.txt" P2_RENTALS_SHA256)
file(SHA256 "${PROJECT_SOURCE_DIR}/portfolio/vehicles.txt" PORTFOLIO_VEHICLES_SHA256)
target_compile_definitions(rental_studio_qtquick_spike PRIVATE
    RENTAL_STUDIO_DEMO_DIR="${PROJECT_SOURCE_DIR}/demo"
    RENTAL_STUDIO_DEMO_VEHICLES_SHA256="${P2_VEHICLES_SHA256}"
    RENTAL_STUDIO_DEMO_RENTALS_SHA256="${P2_RENTALS_SHA256}"
    RENTAL_STUDIO_PORTFOLIO_VEHICLES_SHA256="${PORTFOLIO_VEHICLES_SHA256}")
target_include_directories(rental_studio_qtquick_spike PRIVATE "${PROJECT_SOURCE_DIR}")
target_sources(rental_studio_qtquick_spike PRIVATE
    "${PROJECT_SOURCE_DIR}/vehicle.cpp"
    "${PROJECT_SOURCE_DIR}/car.cpp"
    "${PROJECT_SOURCE_DIR}/motorcycle.cpp"
    "${PROJECT_SOURCE_DIR}/rental.cpp"
    "${PROJECT_SOURCE_DIR}/rentalsystem.cpp")
# Opt in to the standard qrc:/qt/qml prefix for engine.loadFromModule.
qt_policy(SET QTP0001 NEW)
set(RIM_PASSWORD_POLICY "${PROJECT_SOURCE_DIR}/web/shared/password-policy.mjs")
set_source_files_properties("${RIM_PASSWORD_POLICY}" PROPERTIES QT_RESOURCE_ALIAS "password-policy.mjs")
qt_add_qml_module(rental_studio_qtquick_spike
    URI RentalStudioSpike
    VERSION 1.0
    QML_FILES Main.qml ConnectedWorkspace.qml ConnectedAccount.qml AccountAccess.qml PasswordSettings.qml ProfileAvatar.qml SecretEntry.qml AdministratorInsights.qml InsightLinePlot.qml OperationsOverview.qml DashboardMetric.qml FleetAvailabilityCard.qml WorkspaceSidebar.qml WorkspaceHeader.qml WorkspaceClock.qml BrandSignature.qml DesignTokens.qml PrecisionPrimaryButton.qml OverviewAvailabilityPanel.qml FleetStatusPill.qml FocusFrame.qml DangerButton.qml VehicleSilhouette.qml WorkspaceNavButton.qml SidebarGlyph.qml R2LucideIcon.qml FleetAddDialog.qml FleetRemoveDialog.qml P6ArchivedDeleteDialog.qml
              AccessibleTextField.qml DomainMessage.qml RentalStatusLabel.qml
              ConfirmActionDialog.qml StudioDialog.qml StudioButton.qml StudioComboBox.qml StudioSpinBox.qml OverviewMetricCard.qml EditorialVehiclePreview.qml P7FictionalSqlLab.qml P7LabSnapshotCard.qml
              "${RIM_PASSWORD_POLICY}")
include("${CMAKE_CURRENT_SOURCE_DIR}/NativeTests.cmake")
