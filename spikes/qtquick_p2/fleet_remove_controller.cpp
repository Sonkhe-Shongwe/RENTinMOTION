#include "fleet_remove_controller.h"
#include "rentalsystem.h"
#include "src/application/e2/application_repository.h"
#include "vehicle.h"
#include <utility>

FleetRemoveController::FleetRemoveController(
    RentalSystem &system,bool disposable,std::function<void()> afterCommit,
    QObject *parent)
    : QObject(parent),m_writer(system),m_system(&system),
      m_disposable(disposable),m_afterCommit(std::move(afterCommit)) {}

FleetRemoveController::FleetRemoveController(ApplicationRepository &repository,bool enabled,
    std::function<void()> afterCommit,QObject *parent)
    : QObject(parent),m_writer(repository),m_repository(&repository),m_disposable(enabled),m_afterCommit(std::move(afterCommit)) {}

bool FleetRemoveController::hasRentalHistory(const QString &id) const {
    if(m_repository) {
        auto rows=m_repository->rentals();
        if(!rows)return true;
        for(const auto &row:*rows)if(row.vehicleId.compare(id.trimmed(),Qt::CaseInsensitive)==0)return true;
        if(m_repository->supportsReservations()){
            const auto reservations=m_repository->reservations();
            if(!reservations)return true;
            for(const auto &row:*reservations)
                if(row.vehicleId.compare(id.trimmed(),Qt::CaseInsensitive)==0)return true;
        }
        return false;
    }
    return m_system->hasRentalHistoryForVehicle(id);
}

bool FleetRemoveController::canRemoveVehicle(const QString &id) const {
    if(m_repository) {
        const auto v=FleetReadService(*m_repository).vehicleById(id);
        return m_disposable&&v&&v->available&&!hasRentalHistory(v->id);
    }
    const Vehicle *vehicle=m_system->findVehicleById(id);
    return m_disposable && vehicle && !vehicle->getIsRented() &&
           !m_system->hasRentalHistoryForVehicle(vehicle->getId());
}

void FleetRemoveController::clearMessage() {
    if(m_message.isEmpty())return;
    m_message.clear();
    emit messageChanged();
}

bool FleetRemoveController::removeVehicle(
    const QString &id,const QString &confirmation) {
    if(!m_disposable) {
        m_message=QStringLiteral("Vehicle removal is unavailable in this workspace.");
        emit messageChanged();
        return false;
    }
    const auto vehicle=m_repository?FleetReadService(*m_repository).vehicleById(id):FleetReadService(*m_system).vehicleById(id);
    // The C++ service uses case-insensitive lookup; an exact canonical ID
    // avoids deleting an unintended match after a stale UI selection.
    if(!vehicle || id!=vehicle->id) {
        m_message=QStringLiteral("Vehicle is no longer available. Refresh Fleet.");
        emit messageChanged();
        return false;
    }
    if(confirmation!=QStringLiteral("REMOVE ")+vehicle->id) {
        m_message=QStringLiteral("Type the exact confirmation phrase to remove this vehicle.");
        emit messageChanged();
        return false;
    }
    const FleetWriteResult result=m_writer.remove(vehicle->id);
    if(!result.ok()) {
        if(result.error==FleetWriteError::VehicleInUse)
            m_message=QStringLiteral("An active rental still references this vehicle. Return it first.");
        else if(result.error==FleetWriteError::VehicleReferencedByRental)
            m_message=m_repository?QStringLiteral("Rental history still references this vehicle. Preserve its record."):QStringLiteral("Rental history still references this vehicle. Preserve its record or explicitly delete archived contracts first.");
        else
            m_message=QStringLiteral("Vehicle removal failed. No change was saved.");
        emit messageChanged();
        return false;
    }
    if(m_afterCommit)m_afterCommit();
    m_message=QStringLiteral("Vehicle %1 removed from the fleet.").arg(result.vehicleId);
    emit messageChanged();
    return true;
}
