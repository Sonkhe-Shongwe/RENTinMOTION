#include <QAccessible>
#include <QAbstractListModel>
#include <QCommandLineParser>
#include <QCryptographicHash>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QUrl>
#include <QGuiApplication>
#include <QIcon>
#include <QFontDatabase>
#include <QFontInfo>
#include <QScreen>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QQuickItem>
#include <QTimer>
#include <QImage>
#include <QColor>
#include <QTest>
#include <QPointF>
#include <QProcess>
#include <QSortFilterProxyModel>
#include <QTemporaryDir>
#include <QStandardPaths>
#include <QSaveFile>
#include <QLockFile>
#ifdef Q_OS_WIN
#include <qt_windows.h>
#endif
#include "src/application/e2/fictional_workspace.h"
#include "src/application/e2/workspace_recovery.h"
#include "src/application/e2/sqlite_application_repository.h"
#include "p5_synthetic_session.h"
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>
#include <cmath>
#include <algorithm>
#include <cstdio>
#include "rentalsystem.h"
#include "src/application/fleet_read_service.h"
#include "src/application/rental_read_service.h"
#include "src/application/rental_list_model.h"
#include "src/application/rental_quote_service.h"
#include "src/application/rental_confirm_service.h"
#include "src/application/rental_return_controller.h"
#include "src/application/rental_booking_controller.h"
#include "src/application/rental_archive_controller.h"
#include "p6_archived_delete_controller.h"
#include "fleet_add_controller.h"
#include "fleet_photo_store.h"
#include "fleet_remove_controller.h"
#include "motion_policy.h"
#ifdef RENTAL_STUDIO_P7_SQL_LAB
#include "src/application/p7_sandbox/repository_preview_controller.h"
#include "src/application/p7_sandbox/sqlite_read_projection.h"
#include "src/application/p7_sandbox/fictional_fleet_snapshot.h"
#include "src/application/p7_sandbox/fictional_operations_snapshot.h"
#endif

#include "fleet_presentation.h"
#include "reservation_controller.h"
#include "operations_controller.h"
#include "report_controller.h"

static bool readFile(const QString &path, QByteArray *bytes) {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return false;
    *bytes = f.readAll();
    return f.error() == QFile::NoError;
}

#include "reject_write_storage.h"
#include "native_smoke.h"
#include "workspace_bindings.h"
#include "runtime_probe.h"
#include <QElapsedTimer>

#include "launch_options.h"
#include "connected_workspace.h"
#include "portfolio_walkthrough.h"
#include "process_test_harness.h"
#include "e2_native_restart.h"

int main(int argc, char *argv[]) {
    if (argc == 2 && QByteArray(argv[1]) == "--version") {
        const QByteArray version = connectedDesktopVersion().toLatin1();
        std::printf("RENTinMOTION %s\n", version.constData());
        return 0;
    }
    QElapsedTimer startupClock; startupClock.start();
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationDisplayName(QStringLiteral("RENTinMOTION"));
    QGuiApplication::setWindowIcon(QIcon(QStringLiteral(":/rim-brand/app-icon-dark.svg")));
    // Keep the Qt data and settings identity used by existing Local Workspace profiles.
    QCoreApplication::setApplicationName("RentalStudioP2Spike");
    QCoreApplication::setApplicationVersion(connectedDesktopVersion());
    QCommandLineParser parser;
    registerLaunchOptions(parser);
    parser.process(app);
    const auto options = parser.optionNames();
    const bool ownerReview=parser.isSet("owner-review");
    const bool connectedOwnerReview = ownerReview && parser.isSet("connected") && options.size() == 2;
    if(ownerReview && !(options.size()==1 || (options.size()==2 &&
        (parser.isSet("persistent-sqlite-backup") || parser.isSet("persistent-sqlite-restore-candidate")
          || connectedOwnerReview)))) {
        qCritical()<<"Owner review opens a dedicated workspace.";
        return 1;
    }
    if (parser.isSet("local") && options.size()!=1) {
        qCritical() << "Choose one workspace to open.";
        return 1;
    }
    if (parser.isSet("connected") || parser.isSet("connected-smoke")) {
        if (options.size() != 1 && !connectedOwnerReview) {
            qCritical() << "Choose one workspace to open.";
            return 1;
        }
        return runConnectedWorkspace(app, parser.isSet("connected-smoke"), ownerReview);
    }
    const bool livePreview=parser.isSet("ldw-preview");
    const bool liveSmoke=parser.isSet("ldw-preview-smoke");
    const QString livePath=parser.value("ldw-preview");
    if ((liveSmoke && !livePreview) || (livePreview &&
        (parser.optionNames().size()!=(liveSmoke?2:1) || !QDir::isAbsolutePath(livePath) ||
         !QFileInfo(QDir(livePath).filePath("Main.qml")).isFile()))) {
        qCritical()<<"LIVE preview refused: absolute QML directory and exclusive fictional mode required";
        return 81;
    }
    if(parser.isSet("e2-native-restart")) {
        if(parser.optionNames().size()!=1)return 819;
        return e2::nativeRestartParent();
    }
    QString e2Stage;
    for(const QString &stage:{QString("seed"),QString("finish"),QString("verify"),QString("operations"),QString("operations-verify"),QString("fresh-v3"),QString("fresh-v3-verify")})
        if(parser.isSet("e2-native-child-"+stage))e2Stage=stage;
    const bool e2Child=!e2Stage.isEmpty();
    const bool operationsChild=e2Stage=="operations"||e2Stage=="operations-verify";
    const bool defaultPrimary=options.isEmpty();
    const bool explicitPrimary=parser.isSet("local") || parser.isSet("persistent-sqlite-demo");
    const QString e2Root=e2Child?e2::nativeTestRoot():QString{};
    // A marked CI child may exercise the explicit operator flag. Other
    // combined modes and unmarked directories are still refused.
    if(e2Child&&(e2Root.isEmpty()||parser.optionNames().size()!=(explicitPrimary?2:1))) {
        qCritical()<<"E2 child refused: root valid"<<!e2Root.isEmpty()<<"option count"<<parser.optionNames().size();return 819;
    }
    const bool runtimeProbe = parser.isSet("e0-runtime-probe");
    const bool startupProbe = parser.isSet("e0-startup-probe");
    if ((runtimeProbe || startupProbe) && parser.optionNames().size()!=1) {
        qCritical()<<"E0 probe must run alone against disposable fictional portfolio";
        return 1;
    }
    const bool portfolioDemoCapture = parser.isSet("portfolio-demo-capture");
    if (portfolioDemoCapture && parser.optionNames().size() != 1) {
        qCritical() << "Portfolio demo capture must run by itself";
        return 1;
    }
    // Load bundled font only on explicit request. No silent font substitution
    // and no download, file IO, or network access at application runtime.
    QString r2FontTrialFamily;
    if(parser.isSet("r2-font-trial-smoke") && !parser.isSet("r2-font-inter")) {
        qCritical()<<"R2 font trial smoke requires the opt-in Inter font";
        return 1050;
    }
    if(parser.isSet("r2-font-inter")) {
#ifdef RENTAL_STUDIO_R2_INTER_TRIAL
        const int fontId=QFontDatabase::addApplicationFont(
            QStringLiteral(":/r2-fonts/InterVariable.ttf"));
        if(fontId<0 || QFontDatabase::applicationFontFamilies(fontId).isEmpty()) {
            qCritical()<<"R2 pinned Inter font could not load from Qt resources";
            return 1051;
        }
        r2FontTrialFamily=QFontDatabase::applicationFontFamilies(fontId).first();
        if(!r2FontTrialFamily.contains(QStringLiteral("Inter"),Qt::CaseInsensitive)) {
            qCritical()<<"R2 source is not an Inter family"<<r2FontTrialFamily;
            return 1052;
        }
        QFont inter=app.font();
        inter.setFamily(r2FontTrialFamily);
        app.setFont(inter);
#else
        qCritical()<<"R2 font trial is not built into this offline executable";
        return 1053;
#endif
    }
    bool p7SqlLabEnabled=false;
    bool p7SqlLabSmoke=false;
#ifdef RENTAL_STUDIO_P7_SQL_LAB
    p7SqlLabSmoke=parser.isSet("p7-fictional-sql-app-smoke");
    p7SqlLabEnabled=p7SqlLabSmoke || parser.isSet("p7-fictional-sql-lab");
    if(p7SqlLabEnabled &&
       (parser.optionNames().size()!=(p7SqlLabSmoke && parser.isSet("compact")?2:1))) {
        qCritical()<<"P7 fictional Lab cannot be combined with other options";
        return 600;
    }
#endif
    const bool p6Parent=parser.isSet("p6-restart-flow");
    const bool p6Seed=parser.isSet("p6-restart-child-seed");
    const bool p6Update=parser.isSet("p6-restart-child-update");
    const bool p6Final=parser.isSet("p6-restart-child-final");
    const bool p6Child=p6Seed||p6Update||p6Final;
    const bool p6JourneyParent=parser.isSet("p6-integrated-flow");
    const bool p6JourneySeed=parser.isSet("p6-integrated-child-seed");
    const bool p6JourneyFinish=parser.isSet("p6-integrated-child-finish");
    const bool p6JourneyVerify=parser.isSet("p6-integrated-child-verify");
    const bool p6JourneyChild=p6JourneySeed||p6JourneyFinish||p6JourneyVerify;
    if(int(p6JourneyParent)+int(p6JourneySeed)+int(p6JourneyFinish)+
           int(p6JourneyVerify)+int(p6Parent)+int(p6Seed)+
           int(p6Update)+int(p6Final)>1 ||
       ((p6JourneyParent||p6JourneyChild) &&
           parser.optionNames().size()!=(parser.isSet("compact")?2:1))) {
        qCritical()<<"P6 integrated flow switches may not be combined";
        return 470;
    }
    if(int(p6Parent)+int(p6Seed)+int(p6Update)+int(p6Final)>1 ||
       ((p6Parent||p6Child) &&
        parser.optionNames().size()!=(parser.isSet("compact")?2:1))) {
        qCritical()<<"P6 test phases cannot combine with other options";
        return 436;
    }
    const bool seedTest=parser.isSet("p5-session-seed-test");
    const bool reopenTest=parser.isSet("p5-session-reopen-test");
    const bool uiSeedTest=parser.isSet("p5-ui-session-seed-test");
    const bool uiReopenTest=parser.isSet("p5-ui-session-reopen-test");
    const bool uiCleanupTest=parser.isSet("p5-ui-session-clean-test");
    const bool cleanupTest=parser.isSet("p5-session-clean-test") || uiCleanupTest;
    const bool tamperTest=parser.isSet("p5-session-tamper-test");
    const bool lockProbeTest=parser.isSet("p5-session-lock-probe-test");
    const bool failureTest=parser.isSet("p5-ui-write-failure-test");
    const bool sessionTest=seedTest || reopenTest || uiSeedTest ||
                           uiReopenTest || cleanupTest || tamperTest || lockProbeTest;
    const bool persistentDemo=parser.isSet("persistent-fictional-demo") || sessionTest;
    const bool sqlBackup=parser.isSet("persistent-sqlite-backup");
    const bool sqlRestore=parser.isSet("persistent-sqlite-restore-candidate");
    const bool primarySql=defaultPrimary||explicitPrimary||sqlBackup||sqlRestore||e2Child||ownerReview;
    if(primarySql && !defaultPrimary && !ownerReview && options.size()!=((e2Child&&explicitPrimary)?2:1)) {
        qCritical()<<"Persistent SQLite mode must run alone";return 801;
    }
    const bool offlineParitySmoke = parser.isSet("offline-parity-smoke");
    if (offlineParitySmoke && parser.optionNames().size() != 1) {
        qCritical() << "Local parity smoke runs only in the temporary workspace.";
        return 1;
    }
    const bool portfolioShowcase=livePreview || offlineParitySmoke ||
        parser.isSet("portfolio-catalog-smoke") || portfolioDemoCapture || runtimeProbe || startupProbe;
    if(sessionTest) {
        // The UI and non-UI fixture sequences have separate test roots.
        QStandardPaths::setTestModeEnabled(true);
        QCoreApplication::setApplicationName(
            (uiSeedTest||uiReopenTest||uiCleanupTest)
              ? "RentalStudioP5QmlSyntheticTestOnly"
              : "RentalStudioP5SyntheticTestOnly");
    }
    if(sessionTest &&
       int(seedTest)+int(reopenTest)+int(uiSeedTest)+int(uiReopenTest)+
       int(cleanupTest)+int(tamperTest)+int(lockProbeTest)!=1) {
        qCritical()<<"Only one P5 synthetic CI phase is allowed"; return 308;
    }
    // Never run a legacy test which could intentionally mutate fixtures
    // against the fixed persistent demo directory. Explicit mode only.
    if(persistentDemo && parser.optionNames().size()!=1) {
        qCritical()<<"Persistent fictional mode cannot combine with other switches";
        return 309;
    }

    // No source-adjacent storage or external/customer-data CLI argument.
    // For a portable review kit prefer only bundled fake fixtures.
    // Otherwise fall back to source-tree fake fixtures for Qt Creator/CI.
    // No arbitrary --data-dir or real customer path can be supplied.
    const QDir bundled(QDir(QCoreApplication::applicationDirPath()).filePath("demo"));
    const QDir source(bundled.exists()
                      ? bundled.absolutePath()
                      : QStringLiteral(RENTAL_STUDIO_DEMO_DIR));
    QTemporaryDir disposable;
    if (!disposable.isValid()) {
        qCritical() << "Cannot create isolated fixture directory";
        return 2;
    }
    QByteArray beforeVehicles, beforeRentals;
    const QString vehicles = source.filePath("vehicles.txt");
    const QString rentals = source.filePath("rentals.txt");
    if (!primarySql && (!readFile(vehicles, &beforeVehicles) ||
        !readFile(rentals, &beforeRentals))) {
        qCritical() << "Cannot read only fictional demo fixtures";
        return 3;
    }
    // Reject swapped fixtures. Build-time hashes are taken from the exact
    // committed demo files; no customer data is ever accidentally imported.
    const QByteArray vehicleHash =
        QCryptographicHash::hash(beforeVehicles, QCryptographicHash::Sha256).toHex();
    const QByteArray rentalHash =
        QCryptographicHash::hash(beforeRentals, QCryptographicHash::Sha256).toHex();
    if (!primarySql && (vehicleHash != QByteArray(RENTAL_STUDIO_DEMO_VEHICLES_SHA256) ||
        rentalHash != QByteArray(RENTAL_STUDIO_DEMO_RENTALS_SHA256))) {
        qCritical() << "P2 fixture mismatch: refusing non-demo files";
        return 3;
    }
    if (const auto result = prepareP6ProcessTests(
            parser, vehicles, rentals, beforeVehicles, beforeRentals,
            vehicleHash, rentalHash, p6JourneyParent, p6JourneyChild,
            p6JourneySeed, p6JourneyFinish, p6Parent, p6Child, p6Seed, p6Update))
        return *result;
    QString dataDirectory=disposable.path();
    const QByteArray marker=QByteArray("RENTAL_STUDIO_SYNTHETIC_ONLY_V1\n") +
                            vehicleHash + "\n" + rentalHash + "\n";
    if(persistentDemo) {
        QString reason;
        if(cleanupTest) {
            if(!P5SyntheticSession::cleanForTest(marker,&reason)) {
                qCritical()<<"Synthetic cleanup refused"<<reason; return 310;
            }
            qInfo()<<"P5 identified test session cleaned PASS"; return 0;
        }
        if(!P5SyntheticSession::open(beforeVehicles,beforeRentals,marker,&reason)) {
            if(lockProbeTest && reason==
               QStringLiteral("Fictional session already open in another process")) {
                qInfo()<<"P5 simultaneous fictional process correctly refused PASS";
                return 0;
            }
            qCritical()<<"Synthetic-only session refused"<<reason;
            return 311;
        }
        if(lockProbeTest) {
            qCritical()<<"P5 second process incorrectly acquired the fictional ledger";
            return 380;
        }
        dataDirectory=P5SyntheticSession::location();
    } else if(!primarySql && !p6Child && !p6JourneyChild &&
              (!QFile::copy(vehicles, disposable.filePath("vehicles.txt")) ||
               !QFile::copy(rentals, disposable.filePath("rentals.txt")))) {
        qCritical()<<"Cannot create disposable demo copies"; return 3;
    }
    if(p6Child||p6JourneyChild)dataDirectory=QDir::currentPath();
    if(portfolioShowcase) {
        QFile catalog(QStringLiteral(":/portfolio-demo/vehicles.txt"));
        if(!catalog.open(QIODevice::ReadOnly)) {
            qCritical()<<"Missing embedded fictional portfolio catalogue";return 711;
        }
        const QByteArray seed=catalog.readAll();
        const QByteArray sha=QCryptographicHash::hash(
            seed,QCryptographicHash::Sha256).toHex();
        if(sha!=QByteArray(RENTAL_STUDIO_PORTFOLIO_VEHICLES_SHA256)) {
            qCritical()<<"Portfolio catalogue fingerprint mismatch";return 712;
        }
        // Isolated temporary session only; never change the source fixtures.
        QFile copy(QDir(dataDirectory).filePath(QStringLiteral("vehicles.txt")));
        if(!copy.open(QIODevice::WriteOnly|QIODevice::Truncate) ||
           copy.write(seed)!=seed.size()) {
            qCritical()<<"Unable to seed disposable portfolio fleet";return 713;
        }
        copy.close();
    }
    RentalSystem system(
        dataDirectory,
        failureTest ? std::static_pointer_cast<RentalStorage>(
            std::make_shared<P5RejectWriteStorage>())
            : std::shared_ptr<RentalStorage>{});
    // Local Workspace uses the same guarded SQLite storage as earlier releases.
    std::unique_ptr<QLockFile> sqlLock;
    std::unique_ptr<p7fiction::Repository> sqlRepository;
    std::unique_ptr<e2::SqliteApplicationRepository> sqlAdapter;
    QString sqlParent;
    const auto localStartupFailure = [&](int status, const QString &message) {
        if (!e2Child && (defaultPrimary || explicitPrimary || ownerReview)) {
            qWarning().noquote() << message;
#ifdef Q_OS_WIN
            MessageBoxW(nullptr, reinterpret_cast<LPCWSTR>(message.utf16()),
                        L"RENTinMOTION | Local Workspace", MB_OK | MB_ICONWARNING);
#endif
        }
        return status;
    };
    if(primarySql) {
        if(e2Child)qInfo()<<"E2 startup: isolated SQL workspace";
        const QString appData=QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
        QString parent=e2Child?e2Root:appData;
        if(ownerReview&&!appData.isEmpty())parent=QDir(appData).filePath("OwnerAcceptance");
        sqlParent=parent;
        if(parent.isEmpty()||!QDir().mkpath(parent)||QFileInfo(parent).isSymLink()) {
            qCritical()<<"Cannot open local SQLite workspace parent";
            return localStartupFailure(802, QObject::tr("The Local Workspace data folder could not be opened. Check access to your application data and try again."));
        }
        sqlLock=std::make_unique<QLockFile>(QDir(parent).filePath("e2-fictional-v1.lock"));
        if(!sqlLock->tryLock(0)) {
            qCritical()<<"Local SQLite workspace lock is unavailable";
            return localStartupFailure(803, QObject::tr("The Local Workspace could not be opened. Close any other Local Workspace window and try again."));
        }
        if(sqlBackup||sqlRestore) {
            QString reason;
            const bool ok=sqlBackup?e2::WorkspaceRecovery::backup(parent,&reason):e2::WorkspaceRecovery::restoreCandidate(parent,&reason);
            if(!ok){qCritical()<<"SQLite recovery refused"<<reason;return 808;}
            qInfo()<<"Verified fictional recovery candidate published; active workspace unchanged"
                <<(sqlBackup?e2::WorkspaceRecovery::backupLocation(parent):e2::WorkspaceRecovery::restoreLocation(parent));
            return 0;
        }
        const QString path=e2::SeedWorkspace::location(parent);
        const QFileInfo existing(path);
        if(!existing.exists()&&!existing.isSymLink()) {
            QString reason;
            if(!e2::SeedWorkspace::create(parent,&reason,QStringLiteral(":/portfolio-demo/vehicles.txt"),false,ownerReview)) {
                qCritical()<<"SQLite fictional seed refused"<<reason;
                return localStartupFailure(804, QObject::tr("The Local Workspace could not be created."));
            }
        }
        const QFileInfo db(QDir(path).filePath("fictional.sqlite"));
        if(!db.isFile()||db.isSymLink()) {
            qCritical()<<"SQLite database missing or unsafe; no reset performed";
            return localStartupFailure(805, QObject::tr("The Local Workspace database could not be opened. Existing files were preserved."));
        }
        // Explicit primary and marker-constrained native launches share
        // the same verified backup-first migration, under the existing lock.
        // Backup/restore-only commands return above and never activate a schema.
        QString reason;
        // The first three marked stages intentionally exercise historical v2
        // behavior. Normal Local Workspace startup and marked v3 stages use the
        // same complete backup-first v1/v2/v3 activation path.
        const bool useV3=!e2Child||operationsChild||e2Stage=="fresh-v3"||e2Stage=="fresh-v3-verify";
        const bool activated=useV3?e2::WorkspaceRecovery::activatePrimary(parent,&reason):
            e2::WorkspaceRecovery::activateV2(parent,&reason);
        if(!activated){
            qCritical()<<"E3 guarded primary activation refused"<<reason;
            return localStartupFailure(809, QObject::tr("The Local Workspace could not be upgraded. Existing records were preserved."));
        }
        sqlRepository=std::make_unique<p7fiction::Repository>(path,true,useV3);
        if(!sqlRepository->ready()||!sqlRepository->fleetRows()) {
            qCritical()<<"SQLite workspace unavailable; existing records retained";
            return localStartupFailure(806, QObject::tr("The Local Workspace is unavailable. Existing records were preserved."));
        }
        sqlAdapter=std::make_unique<e2::SqliteApplicationRepository>(*sqlRepository);
        dataDirectory=path;
    }
    if(e2Child)qInfo()<<"E2 startup: repository ready; composing controllers";
    auto fleetOwner=primarySql?std::make_unique<FleetController>(*sqlAdapter):std::make_unique<FleetController>(system);
    auto &fleet=*fleetOwner;
    // Photo sidecars live only in the already verified fictional session root.
    // The default demo root is disposed on process exit. Domain records are
    // not modified to contain arbitrary file paths or customer media.
    FleetPhotoStore fleetPhotos(dataDirectory);
    fleetPhotos.setPortfolioShowcase(portfolioShowcase||primarySql);
    // C++ RentalSystem is the identity authority. No default photo is
    // supplied for an unknown ID, a stale ID, or a mismatched vehicle model.
    const FleetPhotoStore::IdentityLookup livePhotoIdentity=[&system,&sqlAdapter](
        const QString &id)->QPair<QString,QString> {
        if(sqlAdapter) {
            const auto row=FleetReadService(*sqlAdapter).vehicleById(id);
            return row?QPair<QString,QString>{row->brand,row->model}:QPair<QString,QString>{};
        }
        const Vehicle *vehicle=system.findVehicleById(id);
        return vehicle
            ? QPair<QString,QString>{vehicle->getBrand(),vehicle->getModel()}
            : QPair<QString,QString>{};
    };
    fleetPhotos.setVehicleIdentityLookup(livePhotoIdentity);
    if(primarySql) {
        // Asynchronous QML image requests must not touch the GUI-thread SQL connection.
        const auto refreshPhotoIdentities=[&fleetPhotos,&sqlAdapter] {
            QHash<QString,QPair<QString,QString>> identities;
            const auto rows=sqlAdapter->fleet();
            if(rows)for(const auto &row:*rows)identities.insert(row.id,{row.brand,row.model});
            fleetPhotos.setVehicleIdentitySnapshot(std::move(identities));
        };
        refreshPhotoIdentities();
        QObject::connect(&fleet,&FleetController::fleetChanged,&fleetPhotos,refreshPhotoIdentities);
    }
    // Photo replacement is explicitly unavailable in the fixed fictional session.
    fleetPhotos.setReplacementEnabled(!persistentDemo);
    if(primarySql)fleet.setCustomPhotoGuard([&fleetPhotos](const QString &id){return fleetPhotos.hasPhotoOverrideEntry(id);});
    const auto afterAdd=[&fleet](const QString &id) {
            fleet.setQuery(QString{});
            fleet.setStatus(QStringLiteral("All"));
            fleet.refreshAfterCommit();
            fleet.selectById(id);
        };
    auto fleetAdminOwner=primarySql?std::make_unique<FleetAddController>(*sqlAdapter,true,afterAdd):std::make_unique<FleetAddController>(system,!persistentDemo,afterAdd);
    auto &fleetAdmin=*fleetAdminOwner;
    fleetAdmin.setPhotoStore(&fleetPhotos);
    const auto afterRemove=[&fleet,&fleetPhotos] {
            // Successful domain removal first, then erase its optional
            // fictional media to prevent an ID reused later showing stale art.
            fleetPhotos.forgetVehicle(fleet.selectedId());
            fleet.clearSelection();
            fleet.refreshAfterCommit();
        };
    auto fleetRemoveOwner=primarySql?std::make_unique<FleetRemoveController>(*sqlAdapter,true,afterRemove):std::make_unique<FleetRemoveController>(system,!persistentDemo,afterRemove);
    auto &fleetRemove=*fleetRemoveOwner;
    auto rentalReadOwner=primarySql?std::make_unique<RentalReadService>(*sqlAdapter):std::make_unique<RentalReadService>(system);
    auto &rentalRead=*rentalReadOwner;
    RentalListModel rentalModel(rentalRead);
    const auto refreshFleet=[&fleet]{fleet.refreshAfterCommit();};
    auto returnOwner=primarySql?std::make_unique<RentalReturnController>(*sqlAdapter,rentalRead,rentalModel,refreshFleet):std::make_unique<RentalReturnController>(system,rentalRead,rentalModel,refreshFleet);
    auto &rentalActions=*returnOwner;
    auto bookingOwner=primarySql?std::make_unique<RentalBookingController>(*sqlAdapter,rentalModel,refreshFleet):std::make_unique<RentalBookingController>(system,rentalModel,refreshFleet);
    auto &bookingActions=*bookingOwner;
    bookingActions.setPersistentFictionalOnly(persistentDemo||primarySql);
    auto archiveOwner=primarySql?std::make_unique<RentalArchiveController>(*sqlAdapter,rentalRead,rentalModel):std::make_unique<RentalArchiveController>(system,rentalRead,rentalModel);
    auto &archiveActions=*archiveOwner;
    P6ArchivedDeleteController archivedDelete(system,rentalRead,rentalModel,!persistentDemo&&!primarySql);
    ReservationController reservationActions(sqlAdapter.get(),[&]{bookingActions.discardPreview();fleet.refreshAfterCommit();rentalModel.refresh();});
    OperationsController operationsActions(sqlAdapter.get(),[&]{bookingActions.discardPreview();fleet.refreshAfterCommit();rentalModel.refresh();});
    ReportController reportActions(sqlRepository.get(),sqlParent);
    if(primarySql&&(!fleet.snapshotAvailable()||!rentalModel.snapshotAvailable()))return 807;
#ifdef RENTAL_STUDIO_P7_SQL_LAB
    // D1 owner authorization is limited to a separate fixed-fictional
    // SQLite workspace in this actual Qt Quick executable. The other three
    // workspaces remain QSaveFile-backed and are NEVER pointed at this repo.
    std::unique_ptr<p7fiction::PreviewController> p7SqlController;
    // Test-only provider fault toggles; never exposed to QML or user input.
    bool p7RefuseFleetReads=false, p7RefuseRentalReads=false;
    bool p7RefuseOperationsReads=false;
    std::unique_ptr<p7fiction::FictionalOperationsSnapshot> p7SqlOverview;
    std::unique_ptr<p7fiction::FictionalFleetSnapshot> p7SqlFleet;
    std::unique_ptr<RentalListModel> p7SqlRentals;
    if(p7SqlLabEnabled) {
        p7SqlController=std::make_unique<p7fiction::PreviewController>();
        if(!p7SqlController->ready()) {
            qCritical()<<"P7 generated-fictional SQL Lab unavailable";
            return 601;
        }
        auto *controller=p7SqlController.get();
        p7SqlOverview=std::make_unique<p7fiction::FictionalOperationsSnapshot>(
            [controller,&p7RefuseOperationsReads]() -> std::optional<p7fiction::FleetRows> {
                if(p7RefuseOperationsReads)return {};
                const auto *repo=controller->testOnlyReadRepository();
                return repo?repo->fleetRows():std::nullopt;
            });
        p7SqlFleet=std::make_unique<p7fiction::FictionalFleetSnapshot>(
            [controller,&p7RefuseFleetReads]() -> std::optional<QList<FleetVehicleSummary>> {
                if(p7RefuseFleetReads)return {};
                const auto *repo=controller->testOnlyReadRepository();
                return repo?p7fiction::ReadProjection(*repo).fleet():std::nullopt;
            });
        p7SqlRentals=std::make_unique<RentalListModel>(
            [controller,&p7RefuseRentalReads]() -> std::optional<QList<RentalRecordSummary>> {
                if(p7RefuseRentalReads)return {};
                const auto *repo=controller->testOnlyReadRepository();
                return repo?p7fiction::ReadProjection(*repo).rentals(QDate(2026,11,2)):
                            std::nullopt;
            });
        QObject::connect(controller,&p7fiction::PreviewController::committed,
                         p7SqlOverview.get(),&p7fiction::FictionalOperationsSnapshot::refresh);
        QObject::connect(controller,&p7fiction::PreviewController::committed,
                         p7SqlFleet.get(),&p7fiction::FictionalFleetSnapshot::refresh);
        QObject::connect(controller,&p7fiction::PreviewController::committed,
                         p7SqlRentals.get(),&RentalListModel::refresh);
        if(!p7SqlOverview->snapshotAvailable() ||
           !p7SqlFleet->snapshotAvailable() ||
           !p7SqlRentals->snapshotAvailable())return 602;
    }
#endif
    if (!primarySql) if (const auto result = runNativePreflightTests(
            parser, sessionTest, seedTest, tamperTest, reopenTest,
            dataDirectory, marker, vehicles, rentals, beforeVehicles, beforeRentals,
            system, fleet, rentalModel, bookingActions))
        return *result;
    // Only the dedicated synthetic smoke can override the OS preference.
    MotionPolicy motion;
    if (parser.isSet("p4-motion-smoke"))
        motion.setTestPreference(parser.isSet("p4-reduce-motion"));
    app.installNativeEventFilter(&motion);
    QObject::connect(&app, &QGuiApplication::applicationStateChanged,
                     &motion, [&motion](Qt::ApplicationState) {
                         motion.refreshFromSystem();
                     });
    QQuickStyle::setStyle("Basic");
    QQmlApplicationEngine engine;
    bindWorkspaceContext(engine, fleetPhotos, motion, r2FontTrialFamily,
        persistentDemo||primarySql, fleet, fleetAdmin, fleetRemove,
        rentalModel, rentalActions, bookingActions, archiveActions, archivedDelete,
        p7SqlLabEnabled,
#ifdef RENTAL_STUDIO_P7_SQL_LAB
        p7SqlController.get(), p7SqlOverview.get(), p7SqlFleet.get(), p7SqlRentals.get()
#else
        nullptr, nullptr, nullptr, nullptr
#endif
    );
    engine.rootContext()->setContextProperty("primarySqliteWorkspace",primarySql);
    engine.rootContext()->setContextProperty("reservationActions",&reservationActions);
    engine.rootContext()->setContextProperty("operationsActions",&operationsActions);
    engine.rootContext()->setContextProperty("reportActions",&reportActions);
    if(e2Child)qInfo()<<"E2 startup: loading Cobalt QML";
    if(livePreview) {
        // Same context, image provider, controllers and embedded resources; no fallback.
        engine.load(QUrl::fromLocalFile(QDir(livePath).filePath("Main.qml")));
    } else {
        engine.loadFromModule("RentalStudioSpike", "Main");
    }
    if(e2Child)qInfo()<<"E2 startup: QML loaded";
    if (engine.rootObjects().isEmpty()) {
        qCritical() << "Qt Quick did not load the P2 window";
        return 5;
    }
    // FUNC-D1: keep a genuine operator launch usable at Windows display
    // scaling. QScreen availableGeometry is in logical Qt pixels and excludes
    // the taskbar. Preserve QML's 1024x660 minimum for tiny/unusable screens;
    // this does NOT claim physical Windows 100/125/150% acceptance.
    auto *startupWindow=qobject_cast<QQuickWindow*>(engine.rootObjects().first());
    if(!startupWindow || !startupWindow->screen()) {
        qCritical()<<"No native screen for Rental Studio desktop window";
        return 600;
    }
    if(livePreview) {
        if(liveSmoke && startupWindow->title()!=parser.value("ldw-preview-smoke")) {
            qCritical()<<"LIVE smoke: external title mismatch"<<startupWindow->title();return 82;
        }
        startupWindow->setTitle(startupWindow->title()+QStringLiteral(" | LIVE fictional preview"));
        qInfo()<<"LIVE fictional preview"<<livePath;
    }
    const QRect startupArea=startupWindow->screen()->availableGeometry();
    const int startupW=std::clamp(startupArea.width()-24,1024,1500);
    const int startupH=std::clamp(startupArea.height()-12,660,860);
    startupWindow->resize(startupW,startupH);
    // Center only inside the actual Qt available desktop rect, including
    // multi-monitor offsets and platform/taskbar work-area reservations.
    startupWindow->setPosition(startupArea.x()+
            std::max(0,(startupArea.width()-startupW)/2),
        startupArea.y()+std::max(0,(startupArea.height()-startupH)/2));
    if (offlineParitySmoke) {
        const auto result = verifyOfflineParity(*startupWindow, rentalModel);
        QByteArray afterVehicles, afterRentals;
        if (!readFile(vehicles, &afterVehicles) || !readFile(rentals, &afterRentals)
            || afterVehicles != beforeVehicles || afterRentals != beforeRentals) {
            qCritical() << "Offline parity smoke modified the input fixtures.";
            return 1;
        }
        return result;
    }
    if(e2Child)qInfo()<<"E2 startup: entering native operator stage";
    if(e2Child)return e2::nativeRestartStage(e2Stage,*startupWindow,fleet,fleetAdmin,fleetRemove,
        fleetPhotos,rentalModel,bookingActions,rentalActions,archiveActions,archivedDelete,reservationActions,operationsActions,reportActions);
    if (runtimeProbe || startupProbe)
        return runRuntimeProbe(*startupWindow, startupClock, startupProbe,
            fleet, rentalModel, bookingActions, rentalActions);
    if (portfolioDemoCapture) {
        QTimer::singleShot(800, &app, [&] {
            const bool ok = capturePortfolioDemo(startupWindow, fleet, rentalModel,
                                                 bookingActions, system);
            if (ok)
                qInfo() << "Portfolio demo: captured fictional booking and return";
            else
                qCritical() << "Portfolio demo capture failed";
            app.exit(ok ? 0 : 1);
        });
        return app.exec();
    }
    if(liveSmoke) {
        QTimer::singleShot(500,&app,[&] {
            QByteArray currentVehicles,currentRentals;
            const bool ok=fleet.totalCount()==131 && fleet.availableCount()==130 &&
                fleet.rentedCount()==1 && rentalModel.count()==2 &&
                readFile(vehicles,&currentVehicles) && readFile(rentals,&currentRentals) &&
                currentVehicles==beforeVehicles && currentRentals==beforeRentals;
            qInfo()<<"LIVE native fixture and external QML smoke"<<ok;
            app.exit(ok?0:83);
        });
        return app.exec();
    }
    if(livePreview)return app.exec();
    // Ordinary default, persistent and SQL Lab modes need no smoke dispatcher.
    if (parser.optionNames().isEmpty() || primarySql ||
        (persistentDemo && !sessionTest) ||
        (p7SqlLabEnabled && !p7SqlLabSmoke))
        return app.exec();
    return runNativeUiSmoke(
        app, parser, engine, startupWindow, startupArea, startupW, startupH,
        disposable, dataDirectory, vehicles, rentals, beforeVehicles, beforeRentals,
        r2FontTrialFamily, persistentDemo, uiSeedTest, uiReopenTest, failureTest,
        p6JourneyChild, p6JourneySeed, p6JourneyFinish, p6JourneyVerify,
        p6Child, p6Seed, p6Update, p6Final,
        system, fleet, fleetPhotos, livePhotoIdentity, fleetAdmin, fleetRemove,
        rentalRead, rentalModel, rentalActions, bookingActions, archiveActions,
        archivedDelete, motion
#ifdef RENTAL_STUDIO_P7_SQL_LAB
        , p7SqlLabSmoke, p7SqlController.get(), p7SqlOverview.get(),
        p7SqlFleet.get(), p7SqlRentals.get(), p7RefuseFleetReads,
        p7RefuseRentalReads, p7RefuseOperationsReads
#endif
    );
}
