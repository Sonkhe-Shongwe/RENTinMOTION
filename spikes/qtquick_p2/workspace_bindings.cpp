#include "workspace_bindings.h"
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "fleet_photo_store.h"
#include "motion_policy.h"
#include "fleet_presentation.h"
#include "fleet_add_controller.h"
#include "fleet_remove_controller.h"
#include "src/application/rental_list_model.h"
#include "src/application/rental_return_controller.h"
#include "src/application/rental_booking_controller.h"
#include "src/application/rental_archive_controller.h"
#include "p6_archived_delete_controller.h"

void bindWorkspaceContext(
    QQmlApplicationEngine &engine,
    FleetPhotoStore &fleetPhotos, MotionPolicy &motion, const QString &r2FontTrialFamily,
    bool persistentDemo, FleetController &fleet,
    FleetAddController &fleetAdmin, FleetRemoveController &fleetRemove,
    RentalListModel &rentalModel, RentalReturnController &rentalActions,
    RentalBookingController &bookingActions, RentalArchiveController &archiveActions,
    P6ArchivedDeleteController &archivedDelete, bool p7SqlLabEnabled,
    QObject *p7SqlController, QObject *p7SqlOverview, QObject *p7SqlFleet,
    QObject *p7SqlRentals) {
    engine.addImageProvider(QStringLiteral("fleetphotos"),
                            new FleetPhotoProvider(fleetPhotos));
    engine.rootContext()->setContextProperty("fleetPhotos", &fleetPhotos);
    engine.rootContext()->setContextProperty("motionPolicy", &motion);
    engine.rootContext()->setContextProperty("r2FontTrialFamily",r2FontTrialFamily);
    engine.rootContext()->setContextProperty("persistentFictionalDemo",persistentDemo);
    engine.rootContext()->setContextProperty("fleet", &fleet);
    engine.rootContext()->setContextProperty("fleetAdmin", &fleetAdmin);
    engine.rootContext()->setContextProperty("fleetRemove", &fleetRemove);
    engine.rootContext()->setContextProperty("rentalsModel", &rentalModel);
    engine.rootContext()->setContextProperty("rentalActions", &rentalActions);
    engine.rootContext()->setContextProperty("bookingActions", &bookingActions);
    engine.rootContext()->setContextProperty("archiveActions", &archiveActions);
    engine.rootContext()->setContextProperty("archivedDelete", &archivedDelete);
    engine.rootContext()->setContextProperty("p7SqlLabEnabled",p7SqlLabEnabled);
    engine.rootContext()->setContextProperty("p7SqlController", p7SqlController);
    engine.rootContext()->setContextProperty("p7SqlOverview", p7SqlOverview);
    engine.rootContext()->setContextProperty("p7SqlFleet", p7SqlFleet);
    engine.rootContext()->setContextProperty("p7SqlRentals", p7SqlRentals);
}
