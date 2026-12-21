#include "src/application/e2/fictional_workspace.h"
#include "src/application/e2/workspace_recovery.h"
#include "src/application/e2/sqlite_application_repository.h"
#include "src/application/e2/operations_report.h"
#include "src/application/e2/legacy_application_repository.h"
#include "src/application/rental_return_controller.h"
#include "src/application/rental_archive_controller.h"
#include "src/application/rental_list_model.h"
#include <QCoreApplication>
#include <QDebug>
using p7fiction::Repository;
using p7fiction::Status;
namespace {
bool check(bool b,const char *message){if(!b)qCritical()<<"E2 FAIL:"<<message;return b;}
QByteArray read(const QString &path){QFile f(path);return f.open(QIODevice::ReadOnly)?f.readAll():QByteArray();}
bool seed(){
    QTemporaryDir root;QString reason;
    const auto v=read(":/e2seed/portfolio/vehicles.txt"),r=read(":/e2seed/demo/rentals.txt");
    if(!check(root.isValid()&&!e2::SeedWorkspace::create(root.path(),&reason,":/e2seed/portfolio/vehicles.txt",true)&&
              !QFileInfo::exists(e2::SeedWorkspace::location(root.path())), "interrupted seed never published"))return false;
    if(!check(e2::SeedWorkspace::create(root.path(),&reason),"publish actual bundled seed")){
        qCritical()<<reason;return false;
    }
    const auto path=e2::SeedWorkspace::location(root.path());
    const QByteArray before=read(QDir(path).filePath("fictional.sqlite"));
    {
        Repository db(path);
        auto rows=db.fleetRows();
        if(!check(db.ready()&&rows&&rows->vehicles.size()==131&&rows->rentals.size()==2&&
                  db.next("C")==122&&db.next("M")==11&&db.next("R")==3&&
                  db.rental("R001")&&db.rental("R001")->totalCents==140000&&
                  db.rental("R002")&&db.rental("R002")->status=="RETURNED"&&
                  !db.quote("C002",1,QDate(2026,12,12)),"reopened seed counts, IDs, history and occupancy"))return false;
    }
    return check(!e2::SeedWorkspace::create(root.path(),&reason)&&
                 before==read(QDir(path).filePath("fictional.sqlite"))&&
                 v==read(":/e2seed/portfolio/vehicles.txt")&&r==read(":/e2seed/demo/rentals.txt"),
                 "duplicate creation refused; database and original resources unchanged");
}
bool refusal(){
    const auto v=read(":/e2seed/portfolio/vehicles.txt"),r=read(":/e2seed/demo/rentals.txt");
    if(!check(e2::parseSeed(v,r).has_value(),"actual seed parse"))return false;
    auto wrong=r;wrong.replace("|1400.00|","|1400.01|");
    auto orphan=r;orphan.replace("|C002|","|C999|");
    auto flags=v;flags.replace("700.00|1|","700.00|0|");
    auto badDate=r;badDate.replace("2026-10-30","2026-02-30");
    auto dup=v+v.left(v.indexOf('\n')+1);
    auto dupRental=r+r.left(r.indexOf('\n')+1);
    auto activeDuplicate=r;activeDuplicate.replace("R002|Demo Customer B|0000000000|C001","R002|Demo Customer B|0000000000|C002");
    activeDuplicate.replace("|2026-10-22|2|450.00|900.00|1|0","||2|450.00|900.00|0|0");
    return check(!e2::parseSeed(v,wrong)&&!e2::parseSeed(v,orphan)&&
                 !e2::parseSeed(flags,r)&&!e2::parseSeed(v,badDate)&&
                 !e2::parseSeed(dup,r)&&!e2::parseSeed(v,dupRental)&&
                 !e2::parseSeed(v,activeDuplicate),"reject malformed fictional seed");
}
// E3-01 commands are exercised on an independent copy, retaining the E2
// test inventory and avoiding changes to its known ID/amount expectations.
bool schemaEvolution(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"E3 v1 migration seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const auto dbFile=QDir(path).filePath("fictional.sqlite");
    const auto before=read(dbFile);
    {
        Repository ordinary(path);
        if(!check(ordinary.ready()&&ordinary.schemaVersion()==1&&!ordinary.upgradeToV2(),
                  "strict v1 path cannot upgrade"))return false;
    }
    {
        Repository enabled(path,true);
        enabled.failNextCommitForTest();
        if(!check(!enabled.upgradeToV2()&&enabled.schemaVersion()==1&&enabled.integrity()&&
                  !enabled.fictionalProfiles()&&enabled.next("C")==122,
                  "transactional version and DDL rollback"))return false;
    }
    if(!check(!before.isEmpty()&&read(dbFile)==before,
              "rollback retained exact v1 database bytes"))return false;
    QString reason;
    if(!check(e2::WorkspaceRecovery::prepareUpgradeCandidate(root.path(),&reason),
              "publish verified copy and upgrade candidate")){qCritical()<<reason;return false;}
    const auto dest=e2::WorkspaceRecovery::upgradeCandidateLocation(root.path());
    {
        Repository strict(dest);
        if(!check(!strict.ready(),"legacy lab refuses v2"))return false;
    }
    {
        Repository upgraded(dest,true);
        const auto profiles=upgraded.fictionalProfiles();
        if(!check(upgraded.ready()&&upgraded.schemaVersion()==2&&upgraded.integrity()&&
                  profiles&&profiles->size()==8&&profiles->first().second=="Fictional Customer 01"&&
                  upgraded.count("vehicles")==131&&upgraded.count("rentals")==2&&
                  upgraded.next("C")==122&&upgraded.next("M")==11&&upgraded.next("R")==3&&
                  upgraded.rental("R001")->totalCents==140000&&upgraded.rental("R002")->totalCents==90000&&
                  !upgraded.upgradeToV2(),"independent v2 reopen and exact retained records"))return false;
    }
    Repository unchanged(path);
    return check(unchanged.ready()&&unchanged.schemaVersion()==1&&
                 read(dbFile)==before&&!e2::WorkspaceRecovery::prepareUpgradeCandidate(root.path(),&reason),
                 "original v1 retained and duplicate candidate refused");
}
bool guardedActivation(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"activation seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const auto file=QDir(path).filePath("fictional.sqlite");
    const auto original=read(file);
    QString reason;
    if(!check(!e2::WorkspaceRecovery::activateV2(root.path(),&reason,true)&&
              read(file)==original,"interruption after backup keeps original v1"))return false;
    const auto backup=e2::WorkspaceRecovery::preUpgradeLocation(root.path());
    {
        Repository saved(backup);
        if(!check(saved.ready()&&saved.schemaVersion()==1&&saved.next("R")==3,
                  "independent preupgrade backup"))return false;
    }
    const auto backupBytes=read(QDir(backup).filePath("fictional.sqlite"));
    if(!check(e2::WorkspaceRecovery::activateV2(root.path(),&reason)&&
              e2::WorkspaceRecovery::activateV2(root.path(),&reason)&&
              read(QDir(backup).filePath("fictional.sqlite"))==backupBytes,
              "retry and idempotent activation without backup overwrite"))return false;
    Repository upgraded(path,true);
    e2::SqliteApplicationRepository adapter(upgraded,[]{return QDate(2026,12,12);});
    const auto today=adapter.today(),end=today.addDays(2);
    const auto profiles=adapter.profiles();
    const auto quote=adapter.previewReservation(1,"c003",today,end);
    if(!check(adapter.supportsReservations()&&profiles&&profiles->size()==8&&quote&&
              quote->vehicleName=="Hyundai i20"&&quote->totalCents==80000,
              "typed fictional profile and exact reviewed quote"))return false;
    auto stale=*quote;stale.totalCents=79999;
    if(!check(adapter.confirmReservation(stale).status==FleetLifecycleResult::Stale&&
              adapter.confirmReservation(*quote).ok()&&
              adapter.confirmReservation(*quote).status==FleetLifecycleResult::Unavailable&&
              adapter.preview("C003",2,today).error==RentalQuoteError::VehicleUnavailable,
              "typed stale and duplicate review and direct booking conflict"))return false;
    const auto result=adapter.convertReservation(1);
    const auto rows=adapter.reservations();
    return check(result.ok()&&result.rentalId=="R003"&&rows&&rows->size()==1&&
                 rows->first().rentalId=="R003"&&rows->first().totalCents==80000&&
                 upgraded.next("R")==4,"typed conversion and coherent reservation snapshot");
}
bool reservationCommands(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"reservation seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const QDate today(2026,12,12),next=today.addDays(3),end=next.addDays(2);
    using p7fiction::Status;
    {
        Repository db(path,true);
        if(!check(db.ready()&&db.upgradeToV2(),"upgrade disposable workspace"))return false;
        if(!check(!db.reservationQuote("C002",1,next,end,today)&&
                  !db.reservationQuote("C003",9,next,end,today)&&
                  !db.reservationQuote("C003",1,today.addDays(-1),next,today)&&
                  !db.reservationQuote("C003",1,next,next,today),"overdue, invalid profile and date guards"))return false;
        const auto first=db.reservationQuote("C003",1,next,end,today);
        if(!check(first&&first->totalCents==80000,"exact future quote"))return false;
        db.failNextCommitForTest();
        if(!check(db.reserve(1,*first,today).status==Status::Failed&&db.reservationRows()->isEmpty(),
                  "reservation rollback"))return false;
        // An independent connection reviews the same interval. The first
        // committed writer wins; the second must recheck under BEGIN IMMEDIATE.
        Repository competitor(path,true);
        const auto competing=competitor.reservationQuote("C003",2,next,end,today);
        if(!check(competing.has_value(),"independent connection reviews before commit"))return false;
        const auto saved=db.reserve(1,*first,today);
        if(!check(competitor.reserve(2,*competing,today).status==Status::Unavailable&&
                  db.reservationRows()->size()==1,"second writer cannot commit stale overlap"))return false;
        if(!check(saved.status==Status::Ok&&saved.id==1&&
                  !db.reservationQuote("C003",2,next.addDays(1),end.addDays(1),today)&&
                  db.reservationQuote("C003",2,end,end.addDays(1),today)&&
                  !db.quote("C003",4,today)&&db.quote("C003",3,today)&&
                  db.retire("C003")==Status::Unavailable&&db.removeUnreferenced("C003")==Status::Unavailable&&
                  db.convertReservation(1,today).status==Status::Unavailable,
                  "overlap, adjacent boundary, direct booking, lifecycle and conversion date guards"))return false;
        auto fleet=db.fleetRows();
        if(!check(fleet&&fleet->reservations.size()==1,"coherent reservation snapshot"))return false;
        for(const auto &v:fleet->vehicles)if(v.id=="C003"){
            if(!check(db.editVehicle(v,"Fictional","Wrong",4,50000)==Status::Unavailable&&
                      db.editVehicle(v,v.brand,v.model,v.spec,50000)==Status::Ok,"identity guard and rate edit"))return false;
        }
        const auto second=db.reservationQuote("C003",2,end,end.addDays(1),today);
        if(!check(second&&second->totalCents==50000&&db.reserve(2,*second,today).id==2&&
                  db.cancelReservation(2)==Status::Ok&&db.cancelReservation(2)==Status::Unavailable&&
                  db.reservationQuote("C003",2,end,end.addDays(1),today),
                  "cancel retains history and releases interval"))return false;
        db.failNextCommitForTest();
        if(!check(db.convertReservation(1,next).status==Status::Failed&&db.next("R")==3&&
                  db.reservationRows()->first().status=="RESERVED","conversion rollback"))return false;
        const auto rental=db.convertReservation(1,next);
        if(!check(rental.status==Status::Ok&&rental.id=="R003"&&db.rental(rental.id)->totalCents==80000&&
                  db.convertReservation(1,next).status==Status::Unavailable&&db.next("R")==4&&
                  db.fleetRows()->reservations.first().status=="CONVERTED",
                  "atomic conversion preserves reserved amount"))return false;
    }
    QString reason;
    if(!check(e2::WorkspaceRecovery::backup(root.path(),&reason)&&
              e2::WorkspaceRecovery::restoreCandidate(root.path(),&reason),"v2 backup restore"))return false;
    Repository reopened(e2::WorkspaceRecovery::restoreLocation(root.path()),true);
    const auto snapshot=reopened.fleetRows();
    return check(reopened.ready()&&snapshot&&snapshot->reservations.size()==2&&
                 snapshot->reservations.first().rentalId=="R003"&&
                 snapshot->reservations.first().totalCents==80000&&
                 snapshot->reservations.last().status=="CANCELLED"&&reopened.next("R")==4,
                 "v2 independent restore retains profile links and reservation history");
}
bool extensionCommands(){
    QTemporaryDir root;
    const QDate today(2026,12,12);
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path())&&
              e2::WorkspaceRecovery::activateV2(root.path()),"operations v2 seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    {
        Repository v2(path,true);
        const auto quote=v2.reservationQuote("C003",1,today,today.addDays(2),today);
        const auto future=v2.reservationQuote("C003",2,today.addDays(4),today.addDays(6),today);
        if(!check(quote&&future&&v2.reserve(1,*quote,today).id==1&&
                  v2.reserve(2,*future,today).id==2&&v2.convertReservation(1,today).id=="R003"&&
                  !v2.upgradeToV3(),"converted booking and future boundary retained in v2"))return false;
        Repository candidate(path,true,true);
        candidate.failNextCommitForTest();
        if(!check(!candidate.upgradeToV3()&&candidate.schemaVersion()==2&&candidate.integrity()&&
                  !candidate.extensionRows(),"v3 DDL and version rollback"))return false;
    }
    const auto bytes=read(QDir(path).filePath("fictional.sqlite"));
    if(!check(e2::WorkspaceRecovery::prepareOperationsCandidate(root.path())&&
              !e2::WorkspaceRecovery::prepareOperationsCandidate(root.path())&&
              read(QDir(path).filePath("fictional.sqlite"))==bytes,
              "independent operations candidate; original v2 unchanged"))return false;
    const auto dest=e2::WorkspaceRecovery::operationsCandidateLocation(root.path());
    {
        Repository strict(dest,true);
        Repository db(dest,true,true);
        Repository competing(dest,true,true);
        if(!check(!strict.ready()&&db.ready()&&db.schemaVersion()==3&&db.extensionRows()->isEmpty()&&
                  db.fleetRows()->reservations.size()==2,"strict v2 refusal and retained v3 records"))return false;
        const auto a=db.extensionQuote("R003",today.addDays(3),today);
        const auto b=competing.extensionQuote("R003",today.addDays(4),today);
        if(!check(a&&b&&a->previousTotalCents==80000&&a->additionalCents==40000&&
                  !db.extensionQuote("R003",today.addDays(5),today)&&
                  !db.extensionQuote("R002",today.addDays(3),today)&&
                  !db.extensionQuote("R001",today.addDays(3),today)&&
                  !db.extensionQuote("R003",today.addDays(2),today),
                  "exact booked rate; reservation, returned, overdue and nonextension guards"))return false;
        db.failNextCommitForTest();
        if(!check(db.extendRental(*a,today)==Status::Failed&&db.extensionRows()->isEmpty()&&
                  db.rental("R003")->totalCents==80000,"extension audit and contract rollback"))return false;
        if(!check(db.extendRental(*a,today)==Status::Ok&&
                  competing.extendRental(*b,today)==Status::Stale&&
                  db.extendRental(*a,today)==Status::Unavailable,"stale/duplicate extension reviews refused"))return false;
        const auto second=db.extensionQuote("R003",today.addDays(4),today);
        if(!check(second&&second->previousTotalCents==120000&&second->additionalCents==40000&&
                  db.extendRental(*second,today)==Status::Ok&&db.rental("R003")->totalCents==160000,
                  "adjacent reservation boundary and cumulative exact cents"))return false;
        const auto snapshot=db.fleetRows();
        if(!check(snapshot&&snapshot->extensions.size()==2&&
                  snapshot->extensions.first().previousTotalCents==80000&&
                  snapshot->reservations.first().totalCents==80000&&
                  snapshot->reservations.first().end==today.addDays(2)&&
                  db.next("R")==4,"converted reservation retains original charge and dates"))return false;
        if(!check(db.returnRental("R003",today,today)==Status::Ok&&db.archive("R003")==Status::Ok&&
                  !db.extensionQuote("R003",today.addDays(5),today),"returned/archived extension refusal"))return false;
    }
    Repository reopened(dest,true,true);
    const auto rows=reopened.fleetRows();
    return check(reopened.ready()&&rows&&rows->extensions.size()==2&&
                 reopened.rental("R003")->status=="ARCHIVED"&&reopened.rental("R003")->totalCents==160000&&
                 read(QDir(path).filePath("fictional.sqlite"))==bytes,
                 "independent v3 restart retains extension history and untouched v2");
}
bool maintenanceInspectionCommands(){
    QTemporaryDir root;
    const QDate today(2026,12,12);
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path())&&
              e2::WorkspaceRecovery::activateV2(root.path()),"operations seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    {
        Repository db(path,true,true);
        if(!check(db.upgradeToV3()&&db.inspectionRows()->isEmpty()&&db.maintenanceRows()->isEmpty(),
                  "v3 tables empty; legacy history never fabricated"))return false;
        e2::SqliteApplicationRepository adapter(db,[today]{return today;});
        const auto from=today.addDays(2),end=today.addDays(4);
        const auto quote=db.quote("C003",2,today);
        if(!check(quote&&adapter.supportsOperations()&&
                  !adapter.scheduleMaintenance("C003","arbitrary",from,end).ok()&&
                  !adapter.scheduleMaintenance("C002","SERVICE",from,end).ok(),
                  "invalid reason and overdue rental refused"))return false;
        db.failNextCommitForTest();
        if(!check(!adapter.scheduleMaintenance("C003","SERVICE",from,end).ok()&&
                  adapter.maintenance()->isEmpty(),"maintenance rollback"))return false;
        const auto saved=adapter.scheduleMaintenance("c003","SERVICE",from,end);
        if(!check(saved.ok()&&saved.id==1&&
                  !db.quote("c003",3,today)&&db.quote("C003",2,today)&&
                  !db.reservationQuote("C003",1,from,end,today)&&
                  db.reservationQuote("C003",1,end,end.addDays(1),today)&&
                  !adapter.scheduleMaintenance("C003","TYRES",from.addDays(1),end.addDays(1)).ok()&&
                  db.retire("C003")==Status::Unavailable&&db.removeUnreferenced("C003")==Status::Unavailable,
                  "maintenance blocks booking, reservation, overlap, retirement and removal"))return false;
        if(!check(adapter.resolveMaintenance(1,true)==FleetLifecycleResult::Unavailable,
                  "cannot complete before scheduled start"))return false;
        if(!check(db.book(*quote,today,"not allowed").status==Status::Invalid,"unknown condition refused"))return false;
        db.failNextCommitForTest();
        if(!check(db.book(*quote,today,"GOOD").status==Status::Failed&&db.inspectionRows()->isEmpty()&&db.next("R")==3,
                  "checkout inspection and booking roll back together"))return false;
        const auto rental=db.book(*quote,today,"GOOD");
        if(!check(rental.status==Status::Ok&&rental.id=="R003"&&
                  !db.extensionQuote("R003",from.addDays(1),today)&&
                  !adapter.scheduleMaintenance("C003","REPAIR",today,from).ok()&&
                  adapter.inspections()->size()==1,"checkout persisted; extension and active rental conflicts"))return false;
        db.failNextCommitForTest();
        if(!check(!adapter.completeInspected("R003",today,"MINOR_WEAR")&&
                  db.rental("R003")->status=="ACTIVE"&&adapter.inspections()->size()==1,
                  "return inspection rollback"))return false;
        if(!check(adapter.completeInspected("r003",today,"MINOR_WEAR")&&
                  !adapter.completeInspected("R003",today,"GOOD")&&
                  adapter.inspections()->size()==2&&db.rental("R003")->totalCents==80000,
                  "immutable explicit return condition and exact money"))return false;
        if(!check(adapter.resolveMaintenance(1,false)==FleetLifecycleResult::Saved&&
                  adapter.resolveMaintenance(1,false)==FleetLifecycleResult::Unavailable&&
                  db.quote("C003",3,today),"cancel frees interval and retains history"))return false;
        const auto m=adapter.scheduleMaintenance("C004","TYRES",today,today.addDays(1));
        FleetReadService reads(adapter);
        const auto maintained=reads.vehicleById("C004");
        if(!check(m.ok()&&m.id==2&&maintained&&maintained->maintenance&&!maintained->available&&!maintained->retired&&
                  adapter.resolveMaintenance(2,true)==FleetLifecycleResult::Saved&&reads.vehicleById("C004")->available,
                  "complete scheduled maintenance after start"))return false;
        const auto reserved=adapter.previewReservation(1,"C004",today,today.addDays(1));
        if(!check(reserved&&adapter.confirmReservation(*reserved).ok()&&
                  !adapter.scheduleMaintenance("C004","REPAIR",today,today.addDays(1)).ok()&&
                  adapter.convertInspected(1,"NEEDS_ATTENTION").ok()&&
                  adapter.inspections()->size()==3,"reservation conflict and atomic inspected conversion"))return false;
    }
    QString reason;
    if(!check(e2::WorkspaceRecovery::backup(root.path(),&reason)&&
              e2::WorkspaceRecovery::restoreCandidate(root.path(),&reason),"v3 recovery with inspections and maintenance"))return false;
    Repository reopened(e2::WorkspaceRecovery::restoreLocation(root.path()),true,true);
    const auto rows=reopened.fleetRows();
    return check(reopened.ready()&&rows&&rows->maintenance.size()==2&&rows->inspections.size()==3&&
                 rows->maintenance.first().status=="CANCELLED"&&rows->maintenance.last().status=="COMPLETED"&&
                 rows->inspections.last().condition=="NEEDS_ATTENTION"&&
                 reopened.rental("R003")->status=="RETURNED"&&reopened.rental("R003")->totalCents==80000,
                 "independent v3 recovery retains operation history and amounts");
}
bool guardedOperationsActivation(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path())&&
              e2::WorkspaceRecovery::activateV2(root.path()),"v2 seed before operations migration"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const auto file=QDir(path).filePath("fictional.sqlite");
    {
        Repository v2(path,true);
        const QDate today(2026,12,12);
        const auto quote=v2.reservationQuote("C003",1,today,today.addDays(2),today);
        if(!check(quote&&v2.reserve(1,*quote,today).status==Status::Ok,"retain used v2 records"))return false;
    }
    const auto before=read(file);
    QString reason;
    if(!check(!e2::WorkspaceRecovery::activateV3(root.path(),&reason,true)&&read(file)==before,
              "interrupt after v2 backup retains original bytes"))return false;
    const auto backup=e2::WorkspaceRecovery::preOperationsLocation(root.path());
    const auto bytes=read(QDir(backup).filePath("fictional.sqlite"));
    {
        Repository v2(backup,true);
        if(!check(v2.ready()&&v2.schemaVersion()==2&&v2.reservationRows()->size()==1,
                  "independent v2 backup retains reservation"))return false;
    }
    if(!check(e2::WorkspaceRecovery::activateV3(root.path(),&reason)&&
              e2::WorkspaceRecovery::activateV3(root.path(),&reason)&&
              read(QDir(backup).filePath("fictional.sqlite"))==bytes,"retry and idempotence retain backup"))return false;
    Repository v3(path,true,true);
    const auto rows=v3.fleetRows();
    return check(v3.ready()&&v3.schemaVersion()==3&&rows&&rows->reservations.size()==1&&
                 rows->reservations.first().totalCents==80000&&rows->extensions.isEmpty()&&
                 rows->maintenance.isEmpty()&&rows->inspections.isEmpty(),"reopen v3 with exact v2 reservation and empty new tables");
}
bool primaryActivation(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"fresh primary seed"))return false;
    QString reason;
    if(!check(e2::WorkspaceRecovery::activatePrimary(root.path(),&reason),"shared primary activation from v1")){qCritical()<<reason;return false;}
    const auto v1=e2::WorkspaceRecovery::preUpgradeLocation(root.path());
    const auto v2=e2::WorkspaceRecovery::preOperationsLocation(root.path());
    const auto bytes1=read(QDir(v1).filePath("fictional.sqlite")),bytes2=read(QDir(v2).filePath("fictional.sqlite"));
    if(!check(!bytes1.isEmpty()&&!bytes2.isEmpty()&&e2::WorkspaceRecovery::activatePrimary(root.path(),&reason)&&
              bytes1==read(QDir(v1).filePath("fictional.sqlite"))&&bytes2==read(QDir(v2).filePath("fictional.sqlite")),
              "idempotent v3 startup retains both backups"))return false;
    Repository original(v1),intermediate(v2,true),active(e2::SeedWorkspace::location(root.path()),true,true);
    const auto rows=active.fleetRows();
    return check(original.ready()&&original.schemaVersion()==1&&intermediate.ready()&&intermediate.schemaVersion()==2&&
                 active.ready()&&active.schemaVersion()==3&&rows&&rows->vehicles.size()==131&&rows->rentals.size()==2&&
                 active.next("R")==3&&rows->extensions.isEmpty()&&rows->maintenance.isEmpty()&&rows->inspections.isEmpty(),
                 "fresh v1/v2/v3 independent records");
}
bool reportingCommands(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path())&&
              e2::WorkspaceRecovery::activatePrimary(root.path()),"reporting v3 seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const auto dbFile=QDir(path).filePath("fictional.sqlite");
    const QDate today(2026,12,12);
    {
        Repository db(path,true,true);
        const auto q=db.reservationQuote("C003",1,today,today.addDays(2),today);
        if(!check(q&&db.reserve(1,*q,today).status==Status::Ok&&
                  db.scheduleMaintenance("C004","SERVICE",today,today.addDays(1),today).status==Status::Ok,
                  "report fixtures"))return false;
        const auto before=read(dbFile);
        e2::ReportService reports(db);
        const auto all=reports.read({"RENTALS","ALL",{},{}});
        const auto active=reports.read({"RENTALS","ACTIVE",{},{}});
        const auto dated=reports.read({"RESERVATIONS","RESERVED",today,today});
        const auto empty=reports.read({"RESERVATIONS","ALL",today.addDays(1),{}});
        const auto maintenance=reports.read({"MAINTENANCE","SCHEDULED",today,today});
        if(!check(all&&all->rows.size()==2&&all->bookedCents==230000&&all->active==1&&all->returned==1&&
                  active&&active->rows.size()==1&&active->bookedCents==140000&&
                  dated&&dated->rows.size()==1&&dated->reservedCents==80000&&dated->bookedCents==0&&
                  empty&&empty->rows.isEmpty()&&empty->reservedCents==0&&
                  maintenance&&maintenance->rows.size()==1&&maintenance->scheduled==1&&
                  !reports.read({"RENTALS","RESERVED",{},{} })&&
                  !reports.read({"RENTALS","ALL",today,today.addDays(-1)}),
                  "exact aggregate, date boundary, empty result and invalid filter"))return false;
        const auto csv=e2::ReportService::csv(*dated);
        const auto dest=root.filePath("reservations.csv");
        if(!check(csv.contains("\"80000\"")&&!csv.contains("Customer")&&!csv.contains("0000000000")&&
                  e2::ReportService::exportNew(*dated,dest)&&read(dest)==csv&&
                  !e2::ReportService::exportNew(*active,dest)&&read(dest)==csv&&
                  !e2::ReportService::exportNew(*active,dbFile)&&
                  e2::ReportService::csv(*reports.read(dated->filter))==csv&&read(dbFile)==before,
                  "deterministic explicit CSV, no overwrite, no contacts, source bytes unchanged"))return false;
        const auto converted=db.convertReservation(1,today,"GOOD");
        if(!check(converted.status==Status::Ok,"report conversion fixture"))return false;
        const auto review=db.extensionQuote(converted.id,today.addDays(3),today);
        if(!check(review&&db.extendRental(*review,today)==Status::Ok,"report extension fixture"))return false;
        const auto post=reports.read({"RENTALS","ALL",{},{}});
        const auto reservations=reports.read({"RESERVATIONS","ALL",{},{}});
        if(!check(post&&post->bookedCents==350000&&reservations&&reservations->reservedCents==0&&
                  reservations->converted==1&&reservations->rows.first().commitmentCents==80000,
                  "effective contract includes extension once; converted amount retained but excluded from outstanding"))return false;
    }
    const auto before=read(dbFile);
    e2::PreferencesStore prefs(root.path());
    const auto defaults=prefs.load();
    if(!check(defaults&&defaults->reportKind=="RENTALS"&&defaults->fleetView=="Gallery"&&
              prefs.save({"MAINTENANCE","COMPLETED","Table"})&&!prefs.save({"RENTALS","RESERVED","Table"}),
              "bounded explicit preferences"))return false;
    const auto loaded=e2::PreferencesStore(root.path()).load();
    return check(loaded&&loaded->reportKind=="MAINTENANCE"&&loaded->reportStatus=="COMPLETED"&&
                 loaded->fleetView=="Table"&&read(dbFile)==before,"independent preference reload, original ledger unchanged");
}
bool fleetLifecycle(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"E3 seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    const QDate today(2026,12,12);
    {
        Repository db(path);
        e2::SqliteApplicationRepository adapter(db,[today]{return today;});
        FleetReadService reads(adapter);
        using Result=FleetLifecycleResult;
        const auto active=reads.vehicleById("C002");
        const auto historic=reads.vehicleById("C001");
        if(!check(active&&historic&&historic->available&&historic->specification>0,
                  "typed reviewed vehicle rows"))return false;
        const FleetEditRequest edit{*historic,"Fictional","Edited",4,12345};
        const FleetEditRequest blocked{*active,"Fictional","Blocked",4,12345};
        if(!check(adapter.editVehicle(blocked)==Result::Unavailable&&
                  adapter.setRetired("C002",true)==Result::Unavailable,
                  "active rental blocks editing and retirement"))return false;
        auto invalid=edit;invalid.dailyCents=100000001;
        auto invalidSpec=edit;invalidSpec.specification=1;
        if(!check(adapter.editVehicle(invalid)==Result::Invalid&&
                  adapter.editVehicle(invalidSpec)==Result::Invalid,
                  "rate and specification bounds"))return false;
        db.failNextCommitForTest();
        if(!check(adapter.editVehicle(edit)==Result::Failed&&
                  reads.vehicleById("C001")->brand==historic->brand,
                  "edit transaction rollback"))return false;
        const auto oldQuote=adapter.preview("C001",3,today);
        if(!check(oldQuote.ok()&&adapter.editVehicle(edit)==Result::Saved&&
                  adapter.editVehicle(edit)==Result::Stale&&
                  adapter.confirm({*oldQuote.quote,"Fictional Demo Session","0000000000"}).error==
                      RentalConfirmationError::QuoteStale&&
                  db.rental("R002")->totalCents==90000&&db.next("C")==122&&db.next("R")==3,
                  "edit preserves ID, immutable booked total, stale review and quote"))return false;
        const auto changed=reads.vehicleById("C001");
        if(!check(changed&&changed->dailyCents==12345&&changed->model=="Edited"&&
                  changed->available&&adapter.preview("C001",3,today).quote->totalCents==37035,
                  "new exact rate only affects future quote"))return false;
        db.failNextCommitForTest();
        if(!check(adapter.setRetired("C001",true)==Result::Failed&&
                  reads.vehicleById("C001")->available&&
                  adapter.setRetired("C001",true)==Result::Saved&&
                  reads.vehicleById("C001")->retired&&!reads.vehicleById("C001")->available&&
                  adapter.preview("C001",3,today).error==RentalQuoteError::VehicleUnavailable&&
                  adapter.setRetired("C001",true)==Result::Unavailable&&
                  adapter.remove("C001").error==FleetWriteError::VehicleReferencedByRental,
                  "retirement rollback, history and booking guard"))return false;
    }
    {
        Repository db(path);
        e2::SqliteApplicationRepository adapter(db,[today]{return today;});
        FleetReadService reads(adapter);
        const auto retired=reads.vehicleById("C001");
        if(!check(retired&&retired->retired&&retired->dailyCents==12345&&
                  adapter.setRetired("C001",false)==FleetLifecycleResult::Saved&&
                  adapter.setRetired("C001",false)==FleetLifecycleResult::Unavailable&&
                  reads.vehicleById("C001")->available&&
                  db.rental("R002")->totalCents==90000&&db.next("C")==122,
                  "independent restart and reactivation"))return false;
    }
    Repository db(path);
    return check(db.ready()&&db.state("C001")=="ACTIVE"&&db.count("vehicles")==131&&
                 db.count("rentals")==2&&db.next("R")==3,"reactivation durable");
}
bool commands(){
    QTemporaryDir root;
    if(!check(root.isValid()&&e2::SeedWorkspace::create(root.path()),"initialize real seed"))return false;
    const auto path=e2::SeedWorkspace::location(root.path());
    {
        Repository db(path);
        const QDate today(2026,12,12);
        e2::SqliteApplicationRepository adapter(db,[today]{return today;});
        FleetWriteService fleet(adapter);
        RentalReadService reads(adapter);
        RentalListModel model(reads);
        if(!check(model.snapshotAvailable()&&model.activeCount()==1&&model.activeBookedValueText()=="1400.00"&&
                  fleet.remove("C001").error==FleetWriteError::VehicleReferencedByRental&&
                  fleet.remove("C002").error==FleetWriteError::VehicleInUse,
                  "returned and active history guard removal"))return false;
        db.failNextCommitForTest();
        if(!check(fleet.remove("C003").error==FleetWriteError::CommitRejected&&db.count("vehicles")==131,
                  "failed remove rolls back"))return false;
        if(!check(fleet.remove("c003").ok()&&db.count("vehicles")==130&&
                  db.next("C")==122,"unreferenced remove keeps ID counter"))return false;
        const auto added=fleet.add({FleetVehicleKind::Car,{},"Fictional","Test",123.45,4,12345});
        const QString id=added.vehicleId;
        if(!check(added.ok()&&id=="C122","next issued ID not reused"))return false;
        RentalQuoteService quotes(adapter);
        RentalConfirmService confirmations(adapter);
        const auto quote=quotes.preview(" c122 ",3);
        if(!check(quote.ok()&&quote.quote->totalCents==37035&&
                  formatBookingCents(quote.quote->totalCents)=="370.35"&&
                  formatBookingCents(std::numeric_limits<qint64>::max())=="92233720368547758.07",
                  "actual application quote exact cents and upper formatting"))return false;
        RentalConfirmationRequest request{*quote.quote,"Fictional Demo Session","0000000000"};
        auto stale=request; ++stale.reviewedQuote.totalCents;
        auto invalid=request; invalid.customerName="Not the fixed fictional placeholder";
        if(!check(confirmations.confirm(stale).error==RentalConfirmationError::QuoteStale&&
                  confirmations.confirm(invalid).error==RentalConfirmationError::InvalidCustomerName&&
                  db.next("R")==3,"reject stale cents and non-placeholder contact"))return false;
        db.failNextCommitForTest();
        if(!check(confirmations.confirm(request).error==RentalConfirmationError::CommitFailed&&
                  db.next("R")==3&&db.count("rentals")==2,"application commit failure and ID rollback"))return false;
        const auto booked=confirmations.confirm(request);
        model.refresh();
        if(!check(model.activeCount()==2&&model.activeBookedValueText()=="1770.35"&&model.amountText("R003")=="370.35","model reads committed exact cents"))return false;
        RentalReturnController returns(adapter,reads,model,[]{});
        RentalArchiveController archives(adapter,reads,model);
        if(!check(booked.ok()&&booked.receipt->rentalId=="R003"&&booked.receipt->totalCents==37035&&
                  confirmations.confirm(request).error==RentalConfirmationError::VehicleUnavailable&&
                  model.locateById(booked.receipt->rentalId)&&returns.canReturnSelected()&&
                  returns.returnSelectedFor(booked.receipt->rentalId)&&archives.canArchiveSelected()&&
                  archives.archiveSelectedFor(booked.receipt->rentalId)&&
                  fleet.remove(id).error==FleetWriteError::VehicleReferencedByRental,"SQL lifecycle and history"))return false;
    }
    // Exercise the same application interface with the original text domain.
    QTemporaryDir legacyRoot;
    if(!check(legacyRoot.isValid(),"legacy fixture directory"))return false;
    RentalSystem legacy(legacyRoot.path(),{},[]{return QDate(2026,12,12);});
    if(!check(legacy.addVehicle(new Car("C001","Fictional","Legacy",123.45,4)),"legacy vehicle"))return false;
    LegacyApplicationRepository legacyAdapter(legacy);
    const auto legacyQuote=RentalQuoteService(legacyAdapter).preview("C001",3);
    if(!check(legacyQuote.ok()&&RentalConfirmService(legacyAdapter).confirm(
        {*legacyQuote.quote,"Fictional Customer","0000000000"}).ok()&&
        legacyAdapter.rentals()->size()==1,"legacy adapter quote and commit parity"))return false;
    {
        Repository reopened(path);
        if(!check(reopened.ready()&&reopened.next("C")==123&&reopened.next("R")==4&&
                 reopened.rental("R003")&&reopened.rental("R003")->status=="ARCHIVED"&&
                 reopened.rental("R003")->totalCents==37035,"independent restart"))return false;
    }
    const auto sourceBytes=read(QDir(path).filePath("fictional.sqlite"));
    QString reason;
    if(!check(!e2::WorkspaceRecovery::backup(root.path(),&reason,true)&&
              !QFileInfo::exists(e2::WorkspaceRecovery::backupLocation(root.path()))&&
              sourceBytes==read(QDir(path).filePath("fictional.sqlite")),"interrupted snapshot retained source"))return false;
    if(!check(e2::WorkspaceRecovery::backup(root.path(),&reason),"verified SQLite backup")){qCritical()<<reason;return false;}
    const auto backup=e2::WorkspaceRecovery::backupLocation(root.path());
    const auto backupBytes=read(QDir(backup).filePath("fictional.sqlite"));
    if(!check(!e2::WorkspaceRecovery::backup(root.path(),&reason)&&
              backupBytes==read(QDir(backup).filePath("fictional.sqlite"))&&
              e2::WorkspaceRecovery::restoreCandidate(root.path(),&reason)&&
              !e2::WorkspaceRecovery::restoreCandidate(root.path(),&reason),
              "duplicate backup/restore refusal and verified candidate"))return false;
    Repository restored(e2::WorkspaceRecovery::restoreLocation(root.path()));
    return check(restored.ready()&&restored.next("C")==123&&restored.next("R")==4&&
                 restored.rental("R003")&&restored.rental("R003")->status=="ARCHIVED"&&
                 restored.rental("R003")->totalCents==37035&&
                 sourceBytes==read(QDir(path).filePath("fictional.sqlite")),
                 "restored candidate retains lifecycle and counters; source unchanged");
}
}
int main(int argc,char **argv){
    QCoreApplication app(argc,argv);
    const auto args=app.arguments();
    if(args.size()!=2)return 2;
    const auto mode=args[1];
    const bool ok=mode=="seed"?seed():mode=="refusal"?refusal():mode=="commands"?(commands()&&fleetLifecycle()&&schemaEvolution()&&reservationCommands()&&guardedActivation()&&extensionCommands()&&maintenanceInspectionCommands()&&guardedOperationsActivation()&&primaryActivation()&&reportingCommands()):false;
    if(ok)qInfo()<<"E2 PRIMARY SEED PASS"<<mode;
    return ok?0:1;
}
