#include "fleet_add_controller.h"
#include "rentalsystem.h"
#include "fleet_photo_store.h"
#include <cmath>
#include <QRegularExpression>
#include <utility>

FleetAddController::FleetAddController(RentalSystem &system,bool disposable,
    std::function<void(const QString &)> afterCommit,QObject *parent)
    : QObject(parent),m_writer(system),m_disposable(disposable),
      m_afterCommit(std::move(afterCommit)) {}

FleetAddController::FleetAddController(ApplicationRepository &repository,bool enabled,
    std::function<void(const QString &)> afterCommit,QObject *parent)
    : QObject(parent),m_writer(repository),m_disposable(enabled),m_sqlMode(true),
      m_afterCommit(std::move(afterCommit)) {}

bool FleetAddController::addVehicle(const QString &kind,const QString &brand,
    const QString &model,double dailyRate,int extra) {
    if(m_sqlMode) {
        m_message=QStringLiteral("Enter the exact decimal rate using the text field.");
        emit messageChanged(); return false;
    }
    if(!m_disposable) {
        m_message=QStringLiteral("Adding vehicles is unavailable in this workspace.");
        emit messageChanged();
        return false;
    }
    if(kind!=QStringLiteral("Car") && kind!=QStringLiteral("Motorcycle")) {
        m_message=QStringLiteral("Choose Car or Motorcycle.");
        emit messageChanged();
        return false;
    }
    if(!std::isfinite(dailyRate) || dailyRate<=0 || dailyRate>1000000 ||
       (kind==QStringLiteral("Car") && (extra<2 || extra>8)) ||
       (kind==QStringLiteral("Motorcycle") && (extra<50 || extra>3000))) {
        m_message=QStringLiteral("Check the rate and vehicle specifications.");
        emit messageChanged();
        return false;
    }
    const FleetAddRequest request{
        kind==QStringLiteral("Car") ? FleetVehicleKind::Car : FleetVehicleKind::Motorcycle,
        QString{},brand,model,dailyRate,extra};
    return commit(request);
}

bool FleetAddController::addVehicleText(const QString &kind,const QString &brand,
    const QString &model,const QString &dailyRate,int extra) {
    if(!m_sqlMode) {
        bool ok=false; const double rate=dailyRate.toDouble(&ok);
        return addVehicle(kind,brand,model,ok?rate:0.0,extra);
    }
    const QString text=dailyRate.trimmed();
    const QRegularExpression decimal(QStringLiteral("^[0-9]{1,7}(?:\\.[0-9]{1,2})?$"));
    const auto parts=text.split(QLatin1Char('.'));
    bool ok=false; const qint64 major=parts.value(0).toLongLong(&ok);
    if(!m_disposable||!decimal.match(text).hasMatch()||!ok||major>1000000||
       (kind!="Car"&&kind!="Motorcycle")) {
        m_message=QStringLiteral("Check the rate and vehicle specifications.");
        emit messageChanged();return false;
    }
    const qint64 cents=major*100+(parts.size()==2?parts[1].leftJustified(2,QLatin1Char('0')).toInt():0);
    if(cents<=0||cents>100000000||
       (kind=="Car"?(extra<2||extra>8):(extra<50||extra>3000))) {
        m_message=QStringLiteral("Check the rate and vehicle specifications.");
        emit messageChanged();return false;
    }
    return commit({kind=="Car"?FleetVehicleKind::Car:FleetVehicleKind::Motorcycle,
        {},brand,model,0.0,extra,cents});
}

bool FleetAddController::commit(const FleetAddRequest &request) {
    const FleetWriteResult result=m_writer.add(request);
    if(!result.ok()) {
        m_message=result.error==FleetWriteError::InvalidDetails
          ? QStringLiteral("Enter a valid brand and model.")
          : QStringLiteral("Vehicle not saved. No fleet change confirmed.");
        emit messageChanged();
        return false;
    }
    // Business record has already committed. A photo is independent optional
    // fictional media; never report an image failure as a rejected vehicle.
    const bool attached=!m_photos || m_photos->saveStagedFor(result.vehicleId);
    if(m_afterCommit)m_afterCommit(result.vehicleId);
    m_message=attached
        ? QStringLiteral("Vehicle %1 added to the fleet.").arg(result.vehicleId)
        : QStringLiteral("Vehicle %1 added; optional photo was not attached.").arg(result.vehicleId);
    emit messageChanged();
    return true;
}
