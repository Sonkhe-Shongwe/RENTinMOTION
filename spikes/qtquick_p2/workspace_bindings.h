#ifndef RENTAL_STUDIO_WORKSPACE_BINDINGS_H
#define RENTAL_STUDIO_WORKSPACE_BINDINGS_H

class QQmlApplicationEngine;
class QObject;
class QString;
class FleetPhotoStore;
class MotionPolicy;
class FleetController;
class FleetAddController;
class FleetRemoveController;
class RentalListModel;
class RentalReturnController;
class RentalBookingController;
class RentalArchiveController;
class P6ArchivedDeleteController;

// Non-owning UI boundary: main owns domain services and keeps them alive
// until the QML engine has shut down. No business rules are implemented here.
void bindWorkspaceContext(
    QQmlApplicationEngine &engine,
    FleetPhotoStore &fleetPhotos, MotionPolicy &motion, const QString &r2FontTrialFamily,
    bool persistentDemo, FleetController &fleet,
    FleetAddController &fleetAdmin, FleetRemoveController &fleetRemove,
    RentalListModel &rentalModel, RentalReturnController &rentalActions,
    RentalBookingController &bookingActions, RentalArchiveController &archiveActions,
    P6ArchivedDeleteController &archivedDelete, bool p7SqlLabEnabled,
    QObject *p7SqlController, QObject *p7SqlOverview, QObject *p7SqlFleet,
    QObject *p7SqlRentals);

#endif
