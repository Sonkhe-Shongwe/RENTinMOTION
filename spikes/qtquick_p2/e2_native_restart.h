#pragma once
// CI-only orchestration of the actual Cobalt executable. No real workspace path.
#include <QCoreApplication>
#include <QGuiApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QTemporaryDir>
#include <QDebug>
#include <QTest>
#include <QSignalSpy>
#include <QQuickWindow>
#include <QQuickItem>
#include <QImage>
#include <QSqlDatabase>
#include <QSqlQuery>
#include "fleet_presentation.h"
#include "reservation_controller.h"
#include "operations_controller.h"
#include "report_controller.h"
#include "fleet_add_controller.h"
#include "fleet_remove_controller.h"
#include "fleet_photo_store.h"
#include "p6_archived_delete_controller.h"
#include "src/application/rental_list_model.h"
#include "src/application/rental_booking_controller.h"
#include "src/application/rental_return_controller.h"
#include "src/application/rental_archive_controller.h"
#include "src/application/e2/workspace_recovery.h"

namespace e2 {
inline QString nativeTestRoot(const QString &path=QDir::currentPath()) {
    const QDir root(path);
    const QFileInfo info(root.absolutePath()), marker(root.filePath("e2-native.marker"));
    const QFileInfo temp(QDir::tempPath());
    QFile file(marker.filePath());
    if(!info.isDir()||info.isSymLink()||
       !info.fileName().startsWith("rental-studio-e2-native-")||
       info.dir().canonicalPath()!=temp.canonicalFilePath()||
       !marker.isFile()||marker.isSymLink()||!file.open(QIODevice::ReadOnly)||
       file.readAll()!="E2 NATIVE FICTIONAL TEST ONLY\n") {
        qCritical()<<"E2 root refused: expected marked direct child of temporary directory";return {};
    }
    return root.absolutePath();
}
inline int nativeRestartParent() {
    QTemporaryDir root(QDir(QDir::tempPath()).filePath("rental-studio-e2-native-XXXXXX"));
    if(!root.isValid())return 820;
    QFile marker(root.filePath("e2-native.marker"));
    const QByteArray token="E2 NATIVE FICTIONAL TEST ONLY\n";
    if(!marker.open(QIODevice::WriteOnly|QIODevice::NewOnly)||
       marker.write(token)!=token.size()||!marker.flush())return 821;
    marker.close();
    if(nativeTestRoot(root.path()).isEmpty())return 825;
    for(const QString &stage:{QString("seed"),QString("finish"),QString("verify"),QString("operations"),QString("operations-verify")}) {
        QProcess child;
        child.setProgram(QCoreApplication::applicationFilePath());
        child.setWorkingDirectory(root.path());
        // Exercise the real explicit operator flag with an independently
        // validated disposable root and stage-only exit.
        child.setArguments({"--persistent-sqlite-demo","--e2-native-child-"+stage});
        child.start();
        if(!child.waitForStarted(10000)||!child.waitForFinished(45000)||
           child.exitStatus()!=QProcess::NormalExit||child.exitCode()!=0) {
            if(child.state()!=QProcess::NotRunning){child.kill();child.waitForFinished(3000);}
            qCritical()<<"E2 native stage failed"<<stage<<child.exitCode()
                       <<child.exitStatus()<<child.errorString()
                       <<child.readAllStandardError()<<child.readAllStandardOutput();
            return 822;
        }
        qInfo()<<"E2 separate native stage PASS"<<stage
               <<child.readAllStandardOutput()<<child.readAllStandardError();
    }
    QString reason;
    if(!WorkspaceRecovery::backup(root.path(),&reason)||
       !WorkspaceRecovery::restoreCandidate(root.path(),&reason)) {
        qCritical()<<"E2 native image recovery failed"<<reason;return 823;
    }
    const auto path=WorkspaceRecovery::restoreLocation(root.path());
    p7fiction::Repository restored(path,true,true);
    p7fiction::Repository preOperations(WorkspaceRecovery::preOperationsLocation(root.path()),true);
    const auto operationRows=restored.fleetRows();
    p7fiction::Repository preUpgrade(WorkspaceRecovery::preUpgradeLocation(root.path()));
    const auto reservationRows=restored.reservationRows();
    FleetPhotoStore restoredPhotos(path);
    restoredPhotos.setVehicleIdentityLookup([&restored](const QString &id)->QPair<QString,QString>{
        const auto rows=restored.fleetRows();
        if(rows)for(const auto &v:rows->vehicles)if(v.id==id)return {v.brand,v.model};
        return {};
    });
    restoredPhotos.setPortfolioShowcase(true);
    const QImage image=restoredPhotos.imageFor("C122");
    const QImage recoveredReference=restoredPhotos.imageFor("C003");
    const auto rental=restored.rental("R003");
    if(!preUpgrade.ready()||preUpgrade.schemaVersion()!=1||preUpgrade.count("vehicles")!=131||preUpgrade.next("R")!=3||
       !preOperations.ready()||preOperations.schemaVersion()!=2||preOperations.next("R")!=5||
       !preOperations.rental("R004")||preOperations.rental("R004")->totalCents!=70000||
       !operationRows||restored.schemaVersion()!=3||operationRows->extensions.size()!=1||
       operationRows->extensions.first().rentalId!="R004"||operationRows->extensions.first().previousTotalCents!=70000||
       operationRows->extensions.first().additionalCents!=35000||operationRows->maintenance.size()!=2||
       operationRows->maintenance.first().status!="CANCELLED"||operationRows->maintenance.last().status!="COMPLETED"||
       operationRows->inspections.size()!=4||!restored.rental("R005")||restored.rental("R005")->status!="RETURNED"||
       restored.rental("R005")->totalCents!=12567||!restored.rental("R006")||restored.rental("R006")->status!="RETURNED"||
       !restored.rental("R004")||restored.rental("R004")->totalCents!=105000||
       !reservationRows||reservationRows->size()!=3||reservationRows->first().status!="CONVERTED"||
       reservationRows->first().rentalId!="R004"||reservationRows->first().totalCents!=70000||
       reservationRows->at(1).status!="CANCELLED"||reservationRows->last().status!="CONVERTED"||reservationRows->last().rentalId!="R006"||
       !restored.ready()||!rental||rental->status!="ARCHIVED"||
       rental->totalCents!=37035||restored.next("C")!=123||restored.next("R")!=7||
       !restoredPhotos.hasCustomPhoto("C122")||image.isNull()||
       image.pixelColor(0,0)!=QColor(24,67,109)||recoveredReference.isNull()||
       recoveredReference!=restoredPhotos.imageFor("C001")||
       restoredPhotos.attributionFor("C003")!=restoredPhotos.attributionFor("C001"))return 824;
    qInfo()<<"E2 NATIVE RESTART AND PHOTO RECOVERY PASS";
    // A distinct marked root exercises a brand-new primary operator launch,
    // sequential v1/v2 backups, then independent v3 reopening without overwrite.
    QTemporaryDir fresh(QDir(QDir::tempPath()).filePath("rental-studio-e2-native-XXXXXX"));
    if(!fresh.isValid())return 862;
    QFile freshMarker(fresh.filePath("e2-native.marker"));
    if(!freshMarker.open(QIODevice::WriteOnly|QIODevice::NewOnly)||
       freshMarker.write(token)!=token.size()||!freshMarker.flush())return 862;
    freshMarker.close();
    if(nativeTestRoot(fresh.path()).isEmpty())return 862;
    const auto readBytes=[](const QString &file){QFile f(file);return f.open(QIODevice::ReadOnly)?f.readAll():QByteArray{};};
    QByteArray v1Bytes,v2Bytes;
    const auto v1File=QDir(WorkspaceRecovery::preUpgradeLocation(fresh.path())).filePath("fictional.sqlite");
    const auto v2File=QDir(WorkspaceRecovery::preOperationsLocation(fresh.path())).filePath("fictional.sqlite");
    for(const QString &stage:{QString("fresh-v3"),QString("fresh-v3-verify")}){
        QProcess child;
        child.setProgram(QCoreApplication::applicationFilePath());
        child.setWorkingDirectory(fresh.path());
        child.setArguments({"--persistent-sqlite-demo","--e2-native-child-"+stage});
        child.start();
        if(!child.waitForStarted(10000)||!child.waitForFinished(45000)||
           child.exitStatus()!=QProcess::NormalExit||child.exitCode()!=0){
            if(child.state()!=QProcess::NotRunning){child.kill();child.waitForFinished(3000);}
            qCritical()<<"E3 fresh primary stage failed"<<stage<<child.exitCode()<<child.readAllStandardError()<<child.readAllStandardOutput();
            return 863;
        }
        if(stage=="fresh-v3"){v1Bytes=readBytes(v1File);v2Bytes=readBytes(v2File);}
        else if(v1Bytes!=readBytes(v1File)||v2Bytes!=readBytes(v2File))return 864;
        qInfo()<<"E3 fresh primary stage PASS"<<stage<<child.readAllStandardOutput()<<child.readAllStandardError();
    }
    p7fiction::Repository freshV1(WorkspaceRecovery::preUpgradeLocation(fresh.path()));
    p7fiction::Repository freshV2(WorkspaceRecovery::preOperationsLocation(fresh.path()),true);
    p7fiction::Repository freshV3(SeedWorkspace::location(fresh.path()),true,true);
    const auto freshRows=freshV3.fleetRows();
    if(v1Bytes.isEmpty()||v2Bytes.isEmpty()||!freshV1.ready()||freshV1.schemaVersion()!=1||
       !freshV2.ready()||freshV2.schemaVersion()!=2||!freshV3.ready()||freshV3.schemaVersion()!=3||
       freshV1.next("R")!=3||freshV2.next("R")!=3||freshV3.next("R")!=3||
       !freshRows||freshRows->vehicles.size()!=131||freshRows->rentals.size()!=2||
       !freshRows->extensions.isEmpty()||!freshRows->inspections.isEmpty()||
       freshRows->maintenance.size()!=1||freshRows->maintenance.first().status!="COMPLETED")return 865;
    QTemporaryDir rentalHistory;
    QString seedError;
    if (!rentalHistory.isValid() || !SeedWorkspace::create(rentalHistory.path(), &seedError,
            QStringLiteral(":/portfolio-demo/vehicles.txt"), false, true)) {
        qCritical() << "Local rental history seed failed:" << seedError;
        return 865;
    }
    p7fiction::Repository rentalHistoryRepo(SeedWorkspace::location(rentalHistory.path()));
    const auto rentalHistoryRows = rentalHistoryRepo.fleetRows();
    if (!rentalHistoryRepo.integrity() || !rentalHistoryRows || rentalHistoryRows->vehicles.size() != 131
        || rentalHistoryRows->rentals.size() != 27) return 865;
    // Export only the explicitly named synthetic UI captures from the
    // independently verified disposable root into the existing CTest output
    // directory. The ledger and other temporary files never leave the root.
    for(const QString &name:{QString("reservationDialog"),QString("operationsDialog"),
                             QString("reportDialog"),QString("report-reviewed"),QString("report-empty"),
                             QString("reservationDialog-records"),QString("operationsDialog-records"),
                             QString("overview-wide"),QString("fleet-wide"),QString("rentals-wide"),
                             QString("overview-compact"),QString("fleet-compact"),QString("rentals-compact")}){
        const QString filename="e4-primary-"+name+".png";
        const QImage image(fresh.filePath(filename));
        if(image.isNull()||image.width()<1024||image.height()<660||!image.save(QDir::current().filePath(filename),"PNG")){
            qCritical()<<"E4 primary capture missing or invalid"<<filename<<image.size();return 897;
        }
        qInfo()<<"E4 primary capture"<<filename<<image.size();
    }
    qInfo()<<"E3 FRESH PRIMARY V1/V2 BACKUPS AND V3 REOPEN PASS";
    return 0;
}
inline int nativeRestartStage(const QString &stage,QQuickWindow &window,
    FleetController &fleet,FleetAddController &admin,FleetRemoveController &remove,
    FleetPhotoStore &photos,RentalListModel &rentals,RentalBookingController &booking,
    RentalReturnController &returns,RentalArchiveController &archive,
    P6ArchivedDeleteController &deletion,ReservationController &reservations,OperationsController &operations,ReportController &reports) {
    const auto check=[](bool ok,const char *message){if(!ok)qCritical()<<"E2 native stage:"<<message;return ok;};
    const auto metric=[&](const char *name,const QString &value) {
        QTest::qWait(100);
        auto *item=window.findChild<QObject*>(QString::fromLatin1(name));
        QString actual=item?item->property("value").toString():QStringLiteral("<missing>");
        if(QString::fromLatin1(name)==QStringLiteral("overviewTotalCard") && value==QStringLiteral("Unavailable")) {
            auto *composition=window.findChild<QQuickItem*>("overviewVehicleComposition");
            auto *total=qobject_cast<QQuickItem*>(item);
            actual=total && !total->isVisible() && composition && composition->isVisible() &&
                composition->property("text").toString()==QStringLiteral("Fleet records unavailable")
                ? QStringLiteral("Unavailable") : QStringLiteral("<incorrect unavailable state>");
        }
        if(actual!=value)qCritical()<<"E2 bound metric mismatch"<<name<<actual<<value;
        return actual==value;
    };
    const auto find=[](const auto &self,QQuickItem *item,const QString &name)->QQuickItem* {
        if(!item)return nullptr;
        if(item->objectName()==name&&item->isVisible())return item;
        for(auto *child:item->childItems())if(auto *hit=self(self,child,name))return hit;
        return nullptr;
    };
    const auto control=[&](const QString &name){return find(find,window.contentItem(),name);};
    const auto press=[&](const QString &name){
        auto *target=control(name);
        if(!target||!target->isEnabled()) {qCritical()<<"E2 missing or disabled QML control"<<name;return false;}
        target->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(&window,Qt::Key_Space);
        QCoreApplication::processEvents();QTest::qWait(155);return true;
    };
    const auto field=[&](const QString &name,const QVariant &value,const char *property="text"){
        auto *item=control(name);
        return item&&item->setProperty(property,value);
    };
    const auto workspace=[&](int value){window.setProperty("workspace",value);QTest::qWait(185);};
    const auto capturePrimary=[&](const QString &name){
        // The existing test launch is confined to a validated marked root.
        // Capture actual pixels after the modal state has settled.
        QTest::qWait(150);
        const QImage image=window.grabWindow();
        if(image.isNull()||!image.save(QDir::current().filePath("e4-primary-"+name+".png"),"PNG")){
            qCritical()<<"E4 could not capture primary UI"<<name<<image.size();
            return false;
        }
        return true;
    };
    QTest::qWait(650);
    auto *mode=window.findChild<QObject*>("sessionModeNotice");
    if(!check(window.isVisible()&&mode&&mode->property("text").toString()=="Local Workspace"&&
              fleet.snapshotAvailable()&&rentals.snapshotAvailable(),"actual Cobalt window and SQLite disclosure"))return 830;
    if(stage=="seed") {
        if(!check(fleet.totalCount()==131&&fleet.availableCount()==130&&
                  metric("overviewValueCard","R 1400.00")&&photos.hasPhoto("C001"),
                  "initial approved catalogue, image and overview"))return 831;
        QImage sample(40,24,QImage::Format_RGB32);sample.fill(QColor(24,67,109));
        const QString imagePath=QDir(QDir::currentPath()).filePath("fictional-test.png");
        workspace(1);
        if(!check(press("fleetAddButton")&&field("fleetAddBrand",QString("Fictional"))&&
                  field("fleetAddModel",QString("Restart Test"))&&field("fleetAddRate",QString("123.456"))&&
                  field("fleetAddExtra",4,"value")&&sample.save(imagePath,"PNG")&&
                  photos.chooseFile(QUrl::fromLocalFile(imagePath))&&press("fleetAddConfirm")&&
                  fleet.totalCount()==131&&control("fleetAddConfirm")&&
                  field("fleetAddRate",QString("123.45"))&&press("fleetAddConfirm")&&
                  fleet.selectedId()=="C122"&&fleet.totalCount()==132&&photos.hasCustomPhoto("C122"),
                  "real QML exact-decimal refusal/addition and scoped image"))return 832;
        auto *search=control("fleetSearchField");
        if(!check(search!=nullptr,"Fleet search field"))return 833;
        search->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(&window,Qt::Key_C);
        QTest::keyClick(&window,Qt::Key_1);
        QTest::keyClick(&window,Qt::Key_2);
        QTest::keyClick(&window,Qt::Key_2);
        QTest::qWait(185);
        if(!check(fleet.selectedVisibleIndex()==0&&fleet.selectedRate()=="123.45"&&
                  press("fleetBookSelectedButton")&&field("bookingDays",3,"value")&&
                  press("bookingPreviewButton")&&booking.quoteSummary().contains("370.35"),
                  "real QML search and exact quote"))return 833;
        auto *customer=control("bookingCustomer"),*phone=control("bookingPhone");
        if(!check(customer&&phone&&!customer->isEnabled()&&!phone->isEnabled()&&
                  press("bookingConfirmButton")&&booking.lastRentalId()=="R003"&&
                  fleet.rentedCount()==2&&!remove.canRemoveVehicle("C122"),
                  "fixed fictional contact and real QML booking"))return 833;
        workspace(0);
        if(!check(metric("overviewValueCard","R 1770.35"),"committed overview"))return 833;
        workspace(2);
        const auto today=QDate::fromString(reservations.todayText(),Qt::ISODate);
        const auto end=today.addDays(2).toString(Qt::ISODate);
        if(!check(reservations.supported()&&press("reservationOpen")&&reservations.available()&&
                  reservations.profiles().size()==8&&field("reservationVehicle",QString("C004"))&&
                  field("reservationEnd",end)&&press("reservationPreview")&&
                  reservations.quoteText().contains("700.00")&&press("reservationConfirm")&&
                  reservations.rows().size()==1&&fleet.rentedCount()==2&&
                  !booking.preview("C004",1),"E3 actual profile/reservation creation and direct booking guard"))return 844;
        if(!check(press("reservationPreview")&&!reservations.canConfirm()&&
                  field("reservationVehicle",QString("C005"))&&
                  field("reservationStart",today.addDays(3).toString(Qt::ISODate))&&
                  field("reservationEnd",today.addDays(4).toString(Qt::ISODate))&&
                  field("reservationProfile",1,"currentIndex")&&press("reservationPreview")&&
                  press("reservationConfirm")&&reservations.rows().size()==2&&
                  press("reservationClose"),"E3 actual overlap refusal and second fictional profile"))return 845;
    } else if(stage=="finish") {
        if(!check(fleet.totalCount()==132&&fleet.rentedCount()==2&&
                  photos.hasCustomPhoto("C122")&&metric("overviewValueCard","R 1770.35")&&
                  rentals.locateById("R003")&&returns.canReturnSelected(),"reopen and locate active booking"))return 834;
        workspace(2);
        if(!check(field("returnLookupField",QString("C122"))&&press("returnLookupButton")&&
                  rentals.selectedRentalId()=="R003"&&press("rentalReturnButton")&&
                  press("rentalReturnConfirm")&&fleet.rentedCount()==1&&rentals.locateById("R003")&&
                  archive.canArchiveSelected()&&press("rentalArchiveButton")&&press("rentalArchiveConfirm")&&
                  !deletion.canDeleteSelected()&&!remove.canRemoveVehicle("C122"),
                  "real QML return/archive and history guard"))return 834;
        workspace(1);
        fleet.selectById("C122");
        if(!check(press("fleetEditButton")&&field("fleetEditModel",QString("Wrong model"))&&
                  press("fleetEditSave")&&control("fleetEditSave")&&fleet.editMessage().contains("custom photo")&&
                  field("fleetEditModel",QString("Restart Test"))&&field("fleetEditRate",QString("125.678"))&&
                  press("fleetEditSave")&&control("fleetEditSave")&&fleet.selectedRate()=="123.45"&&
                  field("fleetEditRate",QString("125.67"))&&press("fleetEditSave")&&
                  fleet.selectedRate()=="125.67"&&photos.hasCustomPhoto("C122"),
                  "E3 actual QML photo identity guard, decimal refusal and edit"))return 838;
        if(!check(press("fleetEditButton")&&press("fleetLifecycleAction")&&press("fleetLifecycleAction")&&
                  fleet.selectedRetired()&&fleet.retiredCount()==1&&fleet.rentedCount()==1&&fleet.availableCount()==130&&
                  !booking.preview("C122",1),"E3 actual QML retirement and occupancy"))return 839;
        // Exercise the real editor against an existing approved reference.
        // C003 starts as Hyundai i20; C001 is the known Toyota Corolla.
        fleet.setStatus("All");fleet.setQuery("");fleet.selectById("C003");
        const QImage original=photos.imageFor("C003");
        const QImage corolla=photos.imageFor("C001");
        const auto priorCredit=photos.attributionFor("C003");
        const auto referenceDetails=photos.photoDetails("C003");
        const auto customDetails=photos.photoDetails("C122");
        const auto missingDetails=photos.photoDetails("C99999999");
        if(!check(referenceDetails.value("available").toBool()&&
                  !referenceDetails.value("custom").toBool()&&
                  referenceDetails.value("credit").toMap()==priorCredit&&
                  customDetails.value("available").toBool()&&customDetails.value("custom").toBool()&&
                  customDetails.value("credit").toMap().value("kind").toString()=="custom"&&
                  !missingDetails.value("available").toBool()&&!missingDetails.value("custom").toBool()&&
                  missingDetails.value("credit").toMap().isEmpty(),
                  "E4 consolidated photo details for reference, custom and absent identity"))return 841;
        if(!check(!original.isNull()&&!corolla.isNull()&&original!=corolla&&
                  !priorCredit.isEmpty()&&!photos.hasCustomPhoto("C003")&&
                  press("fleetEditButton")&&field("fleetEditBrand",QString("Fictional"))&&
                  field("fleetEditModel",QString("Unmapped Test"))&&press("fleetEditSave")&&
                  fleet.selectedName()=="Fictional Unmapped Test"&&!photos.hasPhoto("C003")&&
                  photos.imageFor("C003").isNull()&&photos.attributionFor("C003").isEmpty()&&
                  !photos.photoDetails("C003").value("available").toBool(),
                  "E3 unknown model never inherits former reference"))return 841;
        if(!check(press("fleetEditButton")&&field("fleetEditBrand",QString("Toyota"))&&
                  field("fleetEditModel",QString("Corolla"))&&press("fleetEditSave")&&
                  fleet.selectedName()=="Toyota Corolla"&&photos.hasPhoto("C003")&&
                  photos.imageFor("C003")==corolla&&photos.attributionFor("C003")==photos.attributionFor("C001")&&
                  photos.attributionFor("C003")!=priorCredit&&
                  photos.photoDetails("C003").value("credit").toMap()==photos.attributionFor("C001"),
                  "E3 edited known model receives correct reference pixels and credit"))return 842;
        workspace(0);
        if(!check(metric("overviewValueCard","R 1400.00"),"returned overview"))return 834;
        workspace(2);
        if(!check(press("reservationOpen")&&reservations.rows().size()==2&&
                  reservations.rows().first().toMap().value("profile").toString()=="Ari Mokoena"&&
                  reservations.rows().last().toMap().value("profile").toString()=="Leo Maseko"&&
                  field("reservationPicker",1,"currentIndex")&&press("reservationCancel")&&
                  press("reservationCancel")&&reservations.rows().last().toMap().value("status").toString()=="CANCELLED",
                  "E3 independent reopen and actual cancellation"))return 846;
        if(!check(field("reservationPicker",0,"currentIndex")&&press("reservationConvert")&&
                  press("reservationConvert")&&reservations.rows().first().toMap().value("rental").toString()=="R004"&&
                  rentals.amountText("R004",false)=="700.00"&&fleet.rentedCount()==2&&
                  press("reservationClose"),"E3 actual conversion refreshes fleet and contracts"))return 847;
        workspace(0);
        if(!check(metric("overviewValueCard","R 2100.00"),"E3 converted overview"))return 847;
    } else if(stage=="verify") {
        if(!check(fleet.totalCount()==132&&fleet.rentedCount()==2&&rentals.locateById("R003")&&
                  rentals.selectedContract().value("status").toString()=="Archived"&&
                  rentals.amountText("R003",false)=="370.35"&&
                  photos.hasCustomPhoto("C122")&&!deletion.canDeleteSelected()&&
                  metric("overviewValueCard","R 2100.00"),"independent final restart"))return 835;
        workspace(1);
        fleet.selectById("C003");
        if(!check(fleet.selectedName()=="Toyota Corolla"&&photos.hasPhoto("C003")&&
                  !photos.imageFor("C003").isNull()&&photos.imageFor("C003")==photos.imageFor("C001")&&
                  photos.attributionFor("C003")==photos.attributionFor("C001"),
                  "E3 changed reference identity persists across restart"))return 843;
        fleet.setStatus("Retired");fleet.selectById("C122");
        if(!check(fleet.selectedRetired()&&fleet.selectedRate()=="125.67"&&fleet.selectedVisibleIndex()==0&&
                  fleet.retiredCount()==1&&fleet.rentedCount()==2&&
                  press("fleetEditButton")&&press("fleetLifecycleAction")&&press("fleetLifecycleAction")&&
                  fleet.retiredCount()==0&&fleet.availableCount()==130&&fleet.rentedCount()==2,
                  "E3 independent restart, retired filter and actual QML reactivation"))return 840;
        fleet.setStatus("All");fleet.selectById("C122");
        if(!check(fleet.selectedAvailable()&&fleet.selectedRate()=="125.67"&&photos.hasCustomPhoto("C122")&&
                  rentals.amountText("R003",false)=="370.35","E3 reactivated rate, immutable history and photo"))return 840;
        workspace(0);
        // Genuine SQLite lock, confined to the disposable native test root.
        const QString conn="e2-native-read-lock";
        bool refused=false;
        {
            auto lock=QSqlDatabase::addDatabase("QSQLITE",conn);
            lock.setDatabaseName(QDir(SeedWorkspace::location(QDir::currentPath())).filePath("fictional.sqlite"));
            if(lock.open()) {
                QSqlQuery query(lock);
                if(query.exec("PRAGMA busy_timeout=0")&&query.exec("BEGIN EXCLUSIVE")) {
                    fleet.refreshAfterCommit();
                    rentals.refresh();
                    QTest::qWait(185);
                    refused=check(!fleet.snapshotAvailable()&&!rentals.snapshotAvailable()&&
                        rentals.selectedContract().isEmpty()&&metric("overviewTotalCard","Unavailable")&&
                        metric("overviewActiveCard","Unavailable")&&metric("overviewValueCard","Unavailable")&&
                        control("primaryReadUnavailableNotice")&&
                        !booking.preview("C003",1)&&!booking.canConfirm()&&
                        !admin.addVehicleText("Car","Fictional","Locked","1.00",4),
                        "actual SQL read outage, no false zero, stale details or writes");
                    query.exec("ROLLBACK");
                }
            }
            lock.close();
        }
        QSqlDatabase::removeDatabase(conn);
        if(!refused||!check(press("primaryReadRetryButton")&&fleet.snapshotAvailable()&&
              rentals.snapshotAvailable()&&fleet.totalCount()==132&&fleet.rentedCount()==2&&
              rentals.locateById("R003")&&rentals.amountText("R003",false)=="370.35"&&
              metric("overviewValueCard","R 2100.00")&&!control("primaryReadUnavailableNotice"),
              "actual QML read retry restores unchanged authoritative data"))return 837;
        qInfo()<<"E2 actual SQL lock / unavailable / retry PASS";
        workspace(2);
        if(!check(press("reservationOpen")&&reservations.rows().size()==2&&
                  reservations.rows().first().toMap().value("status").toString()=="CONVERTED"&&
                  reservations.rows().last().toMap().value("status").toString()=="CANCELLED"&&
                  field("reservationPicker",0,"currentIndex")&&control("reservationConvert")&&
                  !control("reservationConvert")->isEnabled()&&
                  rentals.amountText("R004",false)=="700.00"&&press("reservationClose"),
                  "E3 final restart preserves both states and refuses duplicate conversion"))return 848;
    } else if(stage=="operations") {
        const auto today=QDate::fromString(operations.todayText(),Qt::ISODate);
        if(!check(operations.supported()&&today.isValid()&&fleet.totalCount()==132&&fleet.rentedCount()==2&&
                  metric("overviewValueCard","R 2100.00")&&photos.hasCustomPhoto("C122"),
                  "v3 migration retains the used v2 workspace"))return 850;
        workspace(2);
        if(!check(press("operationsOpen")&&operations.available()&&operations.extensions().isEmpty()&&
                  operations.inspections().isEmpty()&&operations.maintenance().isEmpty()&&
                  operations.activeRentals().size()==1&&
                  field("extensionRental",0,"currentIndex")&&
                  field("extensionEnd",today.addDays(3).toString(Qt::ISODate))&&press("extensionPreview")&&
                  operations.canConfirm()&&operations.quoteText().contains("700.00")&&
                  operations.quoteText().contains("350.00")&&press("extensionConfirm")&&
                  rentals.amountText("R004",false)=="1050.00"&&operations.extensions().size()==1,
                  "actual QML extension preview and exact confirmed charge"))return 851;
        if(!check(field("maintenanceVehicle",QString("C005"))&&field("maintenanceReason",0,"currentIndex")&&
                  field("maintenanceEnd",today.addDays(1).toString(Qt::ISODate))&&press("maintenanceSchedule")&&
                  press("maintenanceSchedule")&&operations.maintenance().size()==1&&
                  fleet.maintenanceCount()==1&&fleet.rentedCount()==2&&fleet.availableCount()==129&&
                  press("operationsClose"),"actual maintenance schedule and disjoint occupancy"))return 852;
        workspace(1);fleet.setStatus("Maintenance");fleet.selectById("C005");
        if(!check(fleet.selectedMaintenance()&&!fleet.selectedAvailable()&&fleet.selectedVisibleIndex()==0&&
                  !booking.preview("C005",1),"maintenance filter, selected status and quote refusal"))return 853;
        fleet.setStatus("All");fleet.selectById("C122");
        if(!check(press("fleetBookSelectedButton")&&field("bookingDays",1,"value")&&press("bookingPreviewButton")&&
                  control("bookingConfirmButton")&&!control("bookingConfirmButton")->isEnabled()&&
                  field("bookingInspectionCondition",0,"currentIndex")&&press("bookingConfirmButton")&&
                  booking.lastRentalId()=="R005"&&rentals.amountText("R005",false)=="125.67",
                  "actual inspected checkout requires explicit choice"))return 854;
        workspace(2);
        if(!check(rentals.locateById("R005")&&press("rentalReturnButton")&&control("rentalReturnConfirm")&&
                  !control("rentalReturnConfirm")->isEnabled()&&field("returnInspectionCondition",1,"currentIndex")&&
                  press("rentalReturnConfirm")&&rentals.locateById("R005")&&
                  rentals.selectedContract().value("status").toString()=="Returned",
                  "actual inspected return requires explicit choice"))return 855;
        if(!check(press("operationsOpen")&&operations.inspections().size()==2&&
                  operations.inspections().first().toMap().value("condition").toString()=="GOOD"&&
                  operations.inspections().last().toMap().value("condition").toString()=="MINOR_WEAR"&&
                  press("operationsClose"),"actual inspection history"))return 856;
    } else if(stage=="operations-verify") {
        const auto today=QDate::fromString(operations.todayText(),Qt::ISODate);
        if(!check(operations.supported()&&fleet.maintenanceCount()==1&&fleet.rentedCount()==2&&
                  rentals.amountText("R004",false)=="1050.00"&&rentals.amountText("R005",false)=="125.67"&&
                  photos.hasCustomPhoto("C122")&&metric("overviewValueCard","R 2450.00"),
                  "independent v3 restart preserves extension, maintenance and inspected rental"))return 857;
        workspace(2);
        if(!check(press("operationsOpen")&&operations.extensions().size()==1&&operations.inspections().size()==2&&
                  operations.maintenance().size()==1&&field("maintenancePicker",0,"currentIndex")&&
                  press("maintenanceCancel")&&press("maintenanceCancel")&&fleet.maintenanceCount()==0&&
                  operations.maintenance().first().toMap().value("status").toString()=="CANCELLED",
                  "actual cancel releases availability after restart"))return 858;
        if(!check(field("maintenanceVehicle",QString("C006"))&&field("maintenanceReason",1,"currentIndex")&&
                  field("maintenanceEnd",today.addDays(1).toString(Qt::ISODate))&&press("maintenanceSchedule")&&
                  press("maintenanceSchedule")&&operations.maintenance().size()==2&&
                  field("maintenancePicker",1,"currentIndex")&&press("maintenanceComplete")&&press("maintenanceComplete")&&
                  fleet.maintenanceCount()==0&&operations.maintenance().last().toMap().value("status").toString()=="COMPLETED"&&
                  press("operationsClose"),"actual maintenance completion releases availability"))return 859;
        if(!check(press("reservationOpen")&&field("reservationVehicle",QString("C005"))&&
                  field("reservationEnd",today.addDays(1).toString(Qt::ISODate))&&press("reservationPreview")&&
                  press("reservationConfirm")&&reservations.rows().size()==3&&field("reservationPicker",2,"currentIndex")&&
                  control("reservationConvert")&&!control("reservationConvert")->isEnabled()&&
                  field("reservationInspectionCondition",2,"currentIndex")&&press("reservationConvert")&&press("reservationConvert")&&
                  reservations.rows().last().toMap().value("rental").toString()=="R006"&&press("reservationClose"),
                  "actual inspected reservation conversion after maintenance cancellation"))return 860;
        if(!check(rentals.locateById("R006")&&press("rentalReturnButton")&&
                  field("returnInspectionCondition",0,"currentIndex")&&press("rentalReturnConfirm")&&
                  press("operationsOpen")&&operations.inspections().size()==4&&
                  operations.inspections().at(2).toMap().value("condition").toString()=="NEEDS_ATTENTION"&&
                  operations.inspections().last().toMap().value("condition").toString()=="GOOD"&&press("operationsClose"),
                  "converted rental return and both condition snapshots"))return 861;
        qInfo()<<"E3 actual v3 operations and independent restart PASS";
    } else if(stage=="fresh-v3"||stage=="fresh-v3-verify"){
        if(!check(operations.supported()&&reservations.supported()&&fleet.totalCount()==131&&fleet.rentedCount()==1&&
                  metric("overviewValueCard","R 1400.00"),"fresh primary retains original catalogue and commitments"))return 866;
        workspace(2);
        const auto today=QDate::fromString(operations.todayText(),Qt::ISODate);
        if(stage=="fresh-v3"){
            // Capture the real primary SQLite shell before any fixture mutations,
            // at both established desktop sizes, then restore the original size.
            const QSize originalSize=window.size();
            for(const auto &viewport:{qMakePair(QSize(1500,860),QString("wide")),
                                      qMakePair(QSize(1280,720),QString("compact"))}){
                window.resize(viewport.first);
                QTest::qWait(200);
                for(int page=0;page<3;++page){
                    workspace(page);
                    const QString pageName=QStringList{"overview","fleet","rentals"}.at(page);
                    if(!capturePrimary(pageName+"-"+viewport.second))return 897;
                }
            }
            window.resize(originalSize);
            workspace(2);
            // Exercise actual keyboard opening and Escape for all three
            // operational modals before the normal durable workflows.
            const auto focusRoundTrip=[&](const QString &openerName,const QString &dialogName,
                                          const QString &initialName){
                auto *opener=control(openerName);
                auto *dialog=window.findChild<QObject*>(dialogName);
                if(!opener||!dialog||!press(openerName))return false;
                QQuickItem *initial=nullptr;
                for(int attempt=0;attempt<40;++attempt){
                    initial=control(initialName);
                    if(dialog->property("visible").toBool()&&initial&&initial->hasActiveFocus())break;
                    QTest::qWait(25);
                }
                if(!dialog->property("visible").toBool()||!initial||!initial->hasActiveFocus()||!initial->window()){
                    qCritical()<<"E4 modal initial focus"<<dialogName<<initialName
                               <<dialog->property("visible")<<bool(initial)
                               <<(initial&&initial->hasActiveFocus());
                    return false;
                }
                if(dialogName!="reportDialog"){
                    const bool isReservation=dialogName=="reservationDialog";
                    auto *close=control(isReservation?"reservationClose":"operationsClose");
                    auto *footer=qobject_cast<QQuickItem*>(dialog->property("footer").value<QObject*>());
                    if(!close||!footer||close->parentItem()!=footer||!close->isEnabled()||
                       close->height()<43||close->y()<0||close->y()+close->height()>footer->height()+1){
                        qCritical()<<"E4 persistent modal footer missing or clipped"<<dialogName;
                        return false;
                    }
                    const auto placeholder=[&](const QString &id,const QString &expected){
                        auto *item=control(id);
                        return item&&item->property("currentIndex").toInt()==-1&&
                               item->property("displayText").toString()==expected;
                    };
                    if(isReservation){
                        if(!placeholder("reservationPicker","Select reservation")||
                           !placeholder("reservationInspectionCondition","Select checkout condition"))return false;
                    }else if(!placeholder("extensionRental","Select active rental")||
                             !placeholder("maintenanceReason","Select maintenance reason")||
                             !placeholder("maintenancePicker","Select maintenance record"))return false;
                }
                // The rendered 145 captures exposed elided command labels.
                // Require the full text to fit, including disabled commands.
                const QStringList commands=dialogName=="reservationDialog" ?
                    QStringList{"reservationRefresh","reservationPreview","reservationConfirm","reservationCancel","reservationConvert","reservationClose"} :
                    dialogName=="operationsDialog" ?
                    QStringList{"operationsRefresh","extensionPreview","extensionConfirm","maintenanceSchedule","maintenanceCancel","maintenanceComplete","operationsClose"} :
                    QStringList{"reportRefresh","reportExport","reportClose","reportSavePreferences"};
                for(const QString &name:commands){
                    auto *button=control(name);
                    auto *label=button?qobject_cast<QQuickItem*>(button->property("contentItem").value<QObject*>()):nullptr;
                    if(!button||!label||button->width()+1<button->property("requiredCommandWidth").toReal()||
                       label->property("truncated").toBool()){
                        qCritical()<<"E1 operational command label clipped"<<dialogName<<name
                                   <<(button?button->width():0);
                        return false;
                    }
                }
                if(!capturePrimary(dialogName))return false;
                if(dialogName!="reportDialog"){
                    const bool isReservation=dialogName=="reservationDialog";
                    auto *scroll=control(isReservation?"reservationFormScroll":"operationsFormScroll");
                    auto *record=control(isReservation?"reservationPicker":"maintenancePicker");
                    if(!scroll||!record)return false;
                    record->forceActiveFocus(Qt::TabFocusReason);
                    QTest::qWait(150);
                    const qreal top=record->mapToItem(scroll,QPointF(0,0)).y();
                    if(!record->hasActiveFocus()||top< -1||top+record->height()>scroll->height()+1){
                        qCritical()<<"E1 lower operational record not revealed on keyboard focus"<<dialogName<<top<<record->height()<<scroll->height();
                        return false;
                    }
                    if(!capturePrimary(dialogName+"-records"))return false;
                }
                QTest::keyClick(initial->window(),Qt::Key_Escape);
                for(int attempt=0;attempt<40;++attempt){
                    if(!dialog->property("visible").toBool()&&opener->hasActiveFocus())return true;
                    QTest::qWait(25);
                }
                qCritical()<<"E4 modal Escape/focus return"<<dialogName
                           <<dialog->property("visible")<<opener->hasActiveFocus();
                return false;
            };
            const auto beforeReservations=reservations.rows();
            const auto beforeMaintenance=operations.maintenance();
            const auto beforeExtensions=operations.extensions();
            const auto beforeInspections=operations.inspections();
            const auto beforeFleetCount=fleet.totalCount();
            const auto beforeRented=fleet.rentedCount();
            const auto beforeKind=reports.kind(),beforeStatus=reports.status(),beforeView=reports.fleetView();
            if(!check(focusRoundTrip("reservationOpen","reservationDialog","reservationVehicle")&&
                      focusRoundTrip("operationsOpen","operationsDialog","operationsRefresh")&&
                      focusRoundTrip("reportOpen","reportDialog","reportKind"),
                      "E4 actual keyboard modal open, initial focus, Escape and opener focus return"))return 895;
            if(!check(reservations.rows()==beforeReservations&&operations.maintenance()==beforeMaintenance&&
                      operations.extensions()==beforeExtensions&&operations.inspections()==beforeInspections&&
                      fleet.totalCount()==beforeFleetCount&&fleet.rentedCount()==beforeRented&&
                      reports.kind()==beforeKind&&reports.status()==beforeStatus&&reports.fleetView()==beforeView&&
                      !reservations.canConfirm()&&!operations.canConfirm()&&!reports.available(),
                      "E4 Escape leaves reviewed data and preferences unchanged, clears reviews"))return 896;
        }
        if(!check(press("operationsOpen")&&operations.available()&&operations.inspections().isEmpty()&&
                  operations.extensions().isEmpty(),"fresh primary exposes real operations"))return 867;
        if(stage=="fresh-v3"){
            auto *proxy=qobject_cast<QSortFilterProxyModel*>(fleet.visibleModel());
            auto *source=proxy?proxy->sourceModel():nullptr;
            if(!check(source!=nullptr,"Fleet source model available for refresh regression"))return 889;
            QSignalSpy resets(source,&QAbstractItemModel::modelReset);
            QSignalSpy changes(source,&QAbstractItemModel::dataChanged);
            if(!check(resets.isValid()&&changes.isValid(),"observe Fleet refresh notifications"))return 890;
            if(!check(operations.maintenance().isEmpty()&&field("maintenanceVehicle",QString("C003"))&&
                      field("maintenanceReason",0,"currentIndex")&&field("maintenanceEnd",today.addDays(1).toString(Qt::ISODate))&&
                      press("maintenanceSchedule")&&press("maintenanceSchedule")&&fleet.maintenanceCount()==1&&
                      fleet.availableCount()==129&&press("operationsClose"),"fresh v3 primary can schedule maintenance"))return 868;
            if(!check(resets.isEmpty()&&changes.size()==1,"maintenance refresh updates one Fleet row without reset"))return 891;
            const auto changedIndex=qvariant_cast<QModelIndex>(changes.first().at(0));
            if(!check(changedIndex.isValid()&&changedIndex.data(FleetModel::VehicleId).toString()=="C003"&&
                      changedIndex.data(FleetModel::Maintenance).toBool()&&!changedIndex.data(FleetModel::Available).toBool(),
                      "targeted Fleet notification reflects committed C003 state"))return 892;
            fleet.setStatus("Maintenance");
            if(!check(proxy->rowCount()==1&&proxy->index(0,0).data(FleetModel::VehicleId).toString()=="C003",
                      "dynamic Fleet proxy reflects incremental maintenance state"))return 893;
            fleet.setStatus("All");
            if(!check(proxy->rowCount()==131,"Fleet proxy retains complete catalogue"))return 894;
            if(!check(press("reportOpen")&&reports.available()&&reports.rows().size()==2&&
                      reports.summary().contains("R 2300.00")&&
                      field("reportKind",2,"currentIndex")&&field("reportStatus",1,"currentIndex")&&
                      field("reportFrom",today.toString(Qt::ISODate))&&field("reportTo",today.toString(Qt::ISODate))&&
                      !reports.available()&&press("reportRefresh")&&reports.available()&&reports.rows().size()==1&&
                      reports.summary().contains("Scheduled 1"),"actual report filters and summary"))return 870;
            if(!capturePrimary("report-reviewed"))return 897;
            // Exercise the production Qt Quick chooser, not a synthetic accepted signal.
            // Folder selection is initialized to the marked disposable root; the
            // actual filename field and Save control receive real keyboard input.
            auto *picker=window.findChild<QObject*>("reportCsvPicker");
            const auto folder=QUrl::fromLocalFile(QDir::currentPath());
            const auto readFileBytes=[](const QString &path){
                QFile f(path);return f.open(QIODevice::ReadOnly)?f.readAll():QByteArray{};
            };
            const auto ledger=QDir(SeedWorkspace::location(QDir::currentPath())).filePath("fictional.sqlite");
            const auto original=readFileBytes(ledger);
            if(!check(picker&&!original.isEmpty()&&picker->setProperty("currentFolder",folder)&&
                      press("reportExport"),"open production CSV chooser"))return 873;
            // Qt 6.8 can host a popup in a distinct QQuickWindow. Search only
            // visible windows in this process and deliver events to the actual
            // control's window, rather than assuming the main content tree.
            const auto locate=[&](const auto &predicate)->QQuickItem*{
                const auto walk=[&](const auto &self,QQuickItem *item)->QQuickItem*{
                    if(!item)return nullptr;
                    if(item->isVisible()&&item->isEnabled()&&predicate(item))return item;
                    for(auto *child:item->childItems())if(auto *hit=self(self,child))return hit;
                    return nullptr;
                };
                const auto windows=QGuiApplication::allWindows();
                for(auto *w:windows)if(w&&w->isVisible())
                    if(auto *quick=qobject_cast<QQuickWindow*>(w))
                        if(auto *hit=walk(walk,quick->contentItem()))return hit;
                return nullptr;
            };
            const auto waitForControl=[&](const auto &predicate)->QQuickItem*{
                for(int attempt=0;attempt<40;++attempt){
                    if(auto *hit=locate(predicate))return hit;
                    QTest::qWait(50);
                }
                return nullptr;
            };
            auto *filename=waitForControl([](QQuickItem *item){return item->objectName()=="fileNameTextField";});
            if(!filename||!filename->window()||!picker->property("visible").toBool()){
                qCritical()<<"CSV chooser diagnostic: visible"<<picker->property("visible")
                           <<"parentWindow"<<picker->property("parentWindow")
                           <<"filename found"<<bool(filename)
                           <<"window count"<<QGuiApplication::allWindows().size();
                for(auto *w:QGuiApplication::allWindows())
                    qCritical()<<"CSV window"<<w->metaObject()->className()<<w->title()<<w->isVisible();
                return 874;
            }
            auto *inputWindow=filename->window();
            QSignalSpy accepted(picker,SIGNAL(accepted()));
            QSignalSpy rejected(picker,SIGNAL(rejected()));
            if(!check(accepted.isValid()&&rejected.isValid(),"observe actual chooser completion signals"))return 877;
            // Allow the directory model and opening transition to settle before typing.
            QTest::qWait(300);
            filename->forceActiveFocus(Qt::TabFocusReason);
            QTest::keyClick(inputWindow,Qt::Key_A,Qt::ControlModifier);
            for(const auto key:{Qt::Key_R,Qt::Key_E,Qt::Key_P,Qt::Key_O,Qt::Key_R,Qt::Key_T,
                                Qt::Key_Period,Qt::Key_C,Qt::Key_S,Qt::Key_V})
                QTest::keyClick(inputWindow,key);
            const auto entered=filename->property("text").toString();
            if(!check(entered.compare("report.csv",Qt::CaseInsensitive)==0,"typed new CSV filename"))return 875;
            const auto exportPath=QDir::current().filePath(entered);
            auto *save=waitForControl([](QQuickItem *item){
                return item->property("text").toString()=="Save reviewed CSV"&&
                       item->metaObject()->indexOfSignal("clicked()")>=0;
            });
            if(!check(save&&save->window()&&!QFileInfo::exists(exportPath),"actual chooser Save control and unused destination"))return 876;
            auto *saveWindow=save->window();
            // Clicking the actual button also finishes filename editing. Do not
            // rely on a platform-specific keyboard focus transfer to accept.
            const auto saveCenter=save->mapToScene(QPointF(save->width()/2,save->height()/2)).toPoint();
            QTest::mouseClick(saveWindow,Qt::LeftButton,Qt::NoModifier,saveCenter);
            for(int attempt=0;attempt<60&&(accepted.isEmpty()||picker->property("visible").toBool());++attempt)QTest::qWait(50);
            if(!check(accepted.size()==1&&rejected.isEmpty()&&!picker->property("visible").toBool(),
                      "chooser must emit exactly one accepted and close")){
                qCritical()<<"CSV completion diagnostic"<<accepted.size()<<rejected.size()<<picker->property("visible")
                           <<picker->property("selectedFile")<<reports.message();
                return 878;
            }
            const auto chosen=picker->property("selectedFile").toUrl();
            if(!check(chosen.isLocalFile()&&QFileInfo(chosen.toLocalFile()).absoluteFilePath()==QFileInfo(exportPath).absoluteFilePath(),
                      "chooser must select the typed local destination")){
                qCritical()<<"CSV selected destination"<<chosen<<"expected"<<exportPath;
                return 879;
            }
            for(int attempt=0;attempt<40&&!QFileInfo::exists(exportPath);++attempt)QTest::qWait(50);
            if(!check(reports.message().contains("CSV saved")&&QFileInfo::exists(exportPath),"accepted chooser must save the reviewed report")){
                qCritical()<<"CSV save diagnostic"<<reports.message()<<"snapshot available"<<reports.available()<<"file exists"<<QFileInfo::exists(exportPath);
                return 880;
            }
            const auto exported=readFileBytes(exportPath);
            const QByteArray expected="dataset,id,vehicle_id,status,linked_rental_id,maintenance_reason,start_date,end_date,actual_return_date,daily_cents,booked_commitment_cents\r\n"+
                QByteArray("\"MAINTENANCE\",\"1\",\"C003\",\"SCHEDULED\",\"\",\"SERVICE\",\"")+
                today.toString(Qt::ISODate).toUtf8()+"\",\""+today.addDays(1).toString(Qt::ISODate).toUtf8()+"\",\"\",\"\",\"\"\r\n";
            if(!check(exported==expected,"chooser CSV exact byte parity")){
                qCritical()<<"CSV actual"<<exported.toHex()<<"expected"<<expected.toHex();return 881;
            }
            if(!check(readFileBytes(ledger)==original,"chooser export must leave ledger bytes unchanged"))return 882;
            if(!check(!reports.exportReviewed(QUrl::fromLocalFile(exportPath))&&readFileBytes(exportPath)==exported,
                      "existing CSV must not be overwritten"))return 883;
            // The picker has emitted accepted, but its popup exit/focus transfer
            // can still be in flight. The old press() helper targeted the main
            // window with Space and could return true without any clicked signal.
            // Wait for popup transitions, then use actual pointer input on the
            // visible report controls and observe their own clicked signals.
            QTest::qWait(350);
            auto *view=waitForControl([](QQuickItem *item){return item->objectName()=="reportFleetView";});
            if(!check(view&&view->setProperty("currentIndex",1)&&view->property("currentText").toString()=="Table",
                      "actual preference selector must show Table after chooser closes"))return 884;
            const auto clickReportControl=[&](const QString &name){
                auto *button=waitForControl([&](QQuickItem *item){return item->objectName()==name;});
                if(!button||!button->window())return false;
                QSignalSpy clicked(button,SIGNAL(clicked()));
                if(!clicked.isValid())return false;
                auto *owner=button->window();
                const auto center=button->mapToScene(QPointF(button->width()/2,button->height()/2)).toPoint();
                if(!QRect(QPoint(0,0),owner->size()).contains(center)){
                    qCritical()<<"Report control outside window"<<name<<center<<owner->size();return false;
                }
                QTest::mouseClick(owner,Qt::LeftButton,Qt::NoModifier,center);
                for(int attempt=0;attempt<40&&clicked.isEmpty();++attempt)QTest::qWait(50);
                if(clicked.size()!=1){
                    qCritical()<<"Report control click diagnostic"<<name<<clicked.size()<<center
                               <<owner->isActive()<<owner->activeFocusItem()<<button->hasActiveFocus()
                               <<picker->property("visible");
                    return false;
                }
                return true;
            };
            if(!check(clickReportControl("reportSavePreferences"),
                      "actual preference Save button must emit clicked"))return 887;
            for(int attempt=0;attempt<40&&reports.fleetView()!="Table";++attempt)QTest::qWait(50);
            if(!check(reports.message()=="Workspace preferences saved."&&reports.kind()=="MAINTENANCE"&&
                      reports.status()=="SCHEDULED"&&reports.fleetView()=="Table"&&!window.property("gallery").toBool(),
                      "saved preferences must update Fleet view")){
                qCritical()<<"CSV preferences diagnostic"<<reports.message()<<reports.kind()<<reports.status()
                           <<reports.fleetView()<<window.property("gallery");return 885;
            }
            if(!check(clickReportControl("reportClose"),"actual report Close button must emit clicked"))return 886;
            auto *dialog=window.findChild<QObject*>("reportDialog");
            for(int attempt=0;attempt<40&&dialog&&dialog->property("visible").toBool();++attempt)QTest::qWait(50);
            if(!check(dialog&&!dialog->property("visible").toBool(),"report must close after actual click"))return 888;
            qInfo()<<"E3 actual chooser export and preferences PASS";
        }else{
            if(!check(fleet.maintenanceCount()==1&&operations.maintenance().size()==1&&
                      field("maintenancePicker",0,"currentIndex")&&press("maintenanceComplete")&&press("maintenanceComplete")&&
                      fleet.maintenanceCount()==0&&fleet.availableCount()==130&&press("operationsClose"),
                      "fresh v3 independent reopen and completion"))return 869;
            if(!check(!window.property("gallery").toBool()&&reports.kind()=="MAINTENANCE"&&
                      reports.status()=="SCHEDULED"&&press("reportOpen")&&reports.available()&&
                      reports.rows().isEmpty(),
                      "independent restart applies Fleet and report preferences; empty filtered result"))return 872;
            if(!capturePrimary("report-empty")||!press("reportClose"))return 897;
        }
    } else return 836;
    qInfo()<<"E2 actual Cobalt QML operator controls and bound Overview PASS"<<stage;
    return 0;
}
}
