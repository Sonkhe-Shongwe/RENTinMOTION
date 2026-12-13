#include "runtime_probe.h"
#include "fleet_presentation.h"
#include "fleet_photo_store.h"
#include "src/application/rental_list_model.h"
#include "src/application/rental_booking_controller.h"
#include "src/application/rental_return_controller.h"
#include <QCoreApplication>
#include <QElapsedTimer>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSaveFile>
#include <QScreen>
#include <QSGRendererInterface>
#include <QSysInfo>
#include <QTest>
#include <QDebug>
#include <algorithm>
#include <functional>
#include <vector>
#include <memory>
#include <mutex>

namespace {
QQuickItem *findVisible(QQuickItem *item, const QString &name) {
    if (!item || !item->isVisible()) return nullptr;
    if (item->objectName() == name) return item;
    for (auto *child : item->childItems())
        if (auto *found = findVisible(child, name)) return found;
    return nullptr;
}
double ms(qint64 ns) { return double(ns) / 1000000.0; }
}

int runRuntimeProbe(QQuickWindow &window, const QElapsedTimer &startup,
                    bool startupOnly, FleetController &fleet,
                    RentalListModel &rentals, RentalBookingController &booking,
                    RentalReturnController &returns) {
    if (fleet.totalCount()!=131 || rentals.count()!=2 ||
        QFileInfo::exists(QStringLiteral("e0-runtime-probe.json"))) {
        qCritical()<<"E0 probe requires fresh fictional portfolio and unused output path";
        return 780;
    }
    // Timestamp the actual Qt signal emission, rather than queued GUI
    // delivery which can compress several notifications into microseconds.
    // Shared state survives any in-flight render-thread callback; the
    // callback never touches GUI objects. This is still NOT physical present.
    struct SwapSamples {
        std::mutex mutex;
        std::vector<qint64> times;
    };
    auto samples=std::make_shared<SwapSamples>();
    QObject observer;
    QObject::connect(&window, &QQuickWindow::frameSwapped, &observer,
                     [samples,clock=startup]{
        const std::lock_guard<std::mutex> lock(samples->mutex);
        samples->times.push_back(clock.nsecsElapsed());
    }, Qt::DirectConnection);
    const auto snapshot=[&] {
        const std::lock_guard<std::mutex> lock(samples->mutex);
        return samples->times;
    };
    const auto awaitSwap=[&](qint64 since, int timeoutMs) -> QJsonValue {
        QElapsedTimer timeout; timeout.start();
        do {
            QCoreApplication::processEvents();
            const auto swaps=snapshot();
            const auto it=std::upper_bound(swaps.begin(),swaps.end(),since);
            if(it!=swaps.end()) return QJsonValue(ms(*it-since));
            QTest::qWait(5);
        } while(timeout.elapsed()<timeoutMs);
        return QJsonValue(QJsonValue::Null);
    };
    const auto beforeFirst=startup.nsecsElapsed();
    window.update();
    const auto first=awaitSwap(beforeFirst,3000);
    QScreen *screen=window.screen();
    QJsonObject meta{
        {"qt",QString::fromLatin1(qVersion())},
        {"os",QSysInfo::prettyProductName()},
        {"architecture",QSysInfo::currentCpuArchitecture()},
        {"platform",QGuiApplication::platformName()},
        {"graphics_api_enum",int(window.rendererInterface()->graphicsApi())},
        {"qt_quick_backend",qEnvironmentVariable("QT_QUICK_BACKEND")},
        {"qt_qpa_platform",qEnvironmentVariable("QT_QPA_PLATFORM")},
        {"window_width",window.width()}, {"window_height",window.height()},
        {"device_pixel_ratio",window.devicePixelRatio()},
        {"fixture_vehicles",131}, {"fixture_initial_rentals",2},
        {"reduced_motion",window.property("reducedMotion").toBool()},
        {"timing_kind","Qt direct frameSwapped signal diagnostic; not physical presentation"}
    };
    if(screen) {
        const auto area=screen->availableGeometry(), geometry=screen->geometry();
        meta.insert("work_width",area.width()); meta.insert("work_height",area.height());
        meta.insert("screen_width",geometry.width()); meta.insert("screen_height",geometry.height());
        meta.insert("logical_dpi",screen->logicalDotsPerInch());
        meta.insert("physical_dpi_reported",screen->physicalDotsPerInch());
        meta.insert("refresh_hz_reported",screen->refreshRate());
    }
    QJsonArray trials;
    int failures=0;
    const auto press=[&](const QString &name) {
        auto *item=findVisible(window.contentItem(),name);
        if(!item || !item->isEnabled()) return false;
        item->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(&window,Qt::Key_Space);
        return true;
    };
    const auto waitState=[&](const std::function<bool()> &predicate) {
        QElapsedTimer timer; timer.start();
        do {
            QCoreApplication::processEvents();
            if(predicate()) return true;
            QTest::qWait(5);
        } while(timer.elapsed()<1000);
        return false;
    };
    const auto measure=[&](const QString &kind,int trial,
                           const std::function<bool()> &action,
                           const std::function<bool()> &check,
                           int settleMs,bool render) {
        QCoreApplication::processEvents();
        const bool profileInspector=kind==QStringLiteral("controller_inspector");
        if(profileInspector)FleetPhotoStore::beginSelectionProfile();
        const auto t=startup.nsecsElapsed();
        const bool invoked=action();
        const auto returned=startup.nsecsElapsed();
        const auto photoProfile=profileInspector ? FleetPhotoStore::endSelectionProfile()
                                                 : FleetPhotoSelectionProfile{};
        const bool ok=invoked && waitState(check);
        const auto stateTime=startup.nsecsElapsed();
        // Request no artificial frame for operations: a missing signal is null.
        const auto next=render && ok ? awaitSwap(stateTime,350)
                                     : QJsonValue(QJsonValue::Null);
        QTest::qWait(settleMs);
        // Preserve the legacy state-to-next-swap measure, but also retain the
        // first observed swap after action dispatch. A frame emitted while
        // action() or waitState() runs must not disappear from the diagnostic.
        // Neither signal metric proves meaningful displayed feedback.
        QJsonValue actionSwap(QJsonValue::Null);
        if(render && ok) {
            const auto swaps=snapshot();
            const auto it=std::upper_bound(swaps.begin(),swaps.end(),t);
            if(it!=swaps.end()) actionSwap=QJsonValue(ms(*it-t));
        }
        QJsonArray intervals;
        if(render) {
            const auto swaps=snapshot();
            auto it=std::lower_bound(swaps.begin(),swaps.end(),t);
            if(it!=swaps.end()) {
                auto previous=*it++;
                for(;it!=swaps.end();++it) {
                    intervals.append(ms(*it-previous)); previous=*it;
                }
            }
        }
        QJsonObject row{{"operation",kind},{"trial",trial},{"ok",ok},
            {"command_ms",ms(returned-t)},{"state_observed_ms",ms(stateTime-t)},
            {"state_to_next_qt_swap_ms",next},
            {"action_to_first_observed_qt_swap_ms",actionSwap},
            {"qt_swap_intervals_ms",intervals}};
        if(profileInspector) {
            row.insert("sync_photo_profile",QJsonObject{
                {"details_calls",photoProfile.detailsCalls},{"details_ms",ms(photoProfile.detailsNs)},
                {"availability_calls",photoProfile.availabilityCalls},{"availability_ms",ms(photoProfile.availabilityNs)},
                {"image_calls",photoProfile.imageCalls},{"image_ms",ms(photoProfile.imageNs)},
                {"preview_cache_hits",photoProfile.previewCacheHits},
                {"preview_cache_misses",photoProfile.previewCacheMisses}});
        }
        trials.append(row);
        if(!ok) ++failures;
    };
    if(!startupOnly) {
        QTest::qWait(300);
        // Warm-up the actual portfolio controls before collecting 30 trials.
        press("workspaceNavFleet"); QTest::qWait(250);
        press("workspaceNavOverview"); QTest::qWait(250);
        for(int i=0;i<30;++i) {
            const int target=i%2==0?1:0;
            measure("keyboard_workspace",i,[&]{return press(target==1?"workspaceNavFleet":"workspaceNavOverview");},
                [&]{return window.property("workspace").toInt()==target;},210,true);
        }
        for(int i=0;i<30;++i) {
            const bool target=!window.property("sidebarCollapsed").toBool();
            measure("keyboard_sidebar",i,[&]{return press("sidebarToggleButton");},
                [&]{return window.property("sidebarCollapsed").toBool()==target;},260,true);
        }
        if(!press("workspaceNavFleet") || !waitState([&]{return window.property("workspace").toInt()==1;})) ++failures;
        QTest::qWait(250);
        for(int i=0;i<30;++i) {
            const QString query=i%2==0?QStringLiteral("C001"):QString();
            measure("controller_filter",i,[&]{fleet.setQuery(query);return true;},
                [&]{auto *g=findVisible(window.contentItem(),"fleetGallery");
                    return g && g->property("count").toInt()==(query.isEmpty()?131:1);},60,true);
        }
        fleet.setQuery(QString()); QTest::qWait(100);
        for(int i=0;i<30;++i) {
            const QString id=i%2==0?QStringLiteral("C001"):QStringLiteral("C003");
            measure("controller_inspector",i,[&]{fleet.selectById(id);return true;},
                [&]{return fleet.selectedId()==id;},110,true);
        }
        for(int i=0;i<30;++i) {
            double y=0;
            measure("programmatic_gallery_scroll",i,[&]{
                auto *g=findVisible(window.contentItem(),"fleetGallery");
                if(!g)return false;
                const double limit=std::max(0.0,g->property("contentHeight").toDouble()-g->height());
                if(limit<10)return false;
                y=i%2==0?std::min(350.0,limit):0.0;
                return g->setProperty("contentY",y);
            },[&]{auto *g=findVisible(window.contentItem(),"fleetGallery");
                return g && qAbs(g->property("contentY").toDouble()-y)<2.0;},100,true);
        }
        // Separate domain timing from visual feedback. All writes happen
        // only in the original temporary portfolio workspace; return each
        // newly booked fictional vehicle before the next repetition.
        for(int i=0;i<30;++i) {
            measure("controller_quote_valid",i,[&]{return booking.preview("C001",2);},
                [&]{return booking.canConfirm();},0,false);
            measure("controller_booking_rejected",i,[&]{return !booking.confirm("", "0000000000");},
                [&]{return rentals.activeCount()==1;},0,false);
            if(!booking.preview("C001",2)) {++failures;break;}
            measure("controller_booking_commit",i,[&]{return booking.confirm("Fictional Runtime Probe","0000000000");},
                [&]{return rentals.activeCount()==2 && !booking.lastRentalId().isEmpty();},0,false);
            const auto id=booking.lastRentalId();
            if(rentals.activeCount()!=2 || !rentals.selectById(id) ||
                !returns.returnSelectedFor(id) || rentals.activeCount()!=1) {++failures;break;}
        }
    }
    QJsonObject result{{"schema",1},{"mode",startupOnly?"startup":"runtime"},
        {"metadata",meta},{"startup_ms_to_first_observed_qt_swap",
            first.isNull()?QJsonValue(QJsonValue::Null):QJsonValue(ms(beforeFirst)+first.toDouble())},
        {"operation_failures",failures},{"trials",trials}};
    QSaveFile output(QStringLiteral("e0-runtime-probe.json"));
    const auto bytes=QJsonDocument(result).toJson();
    if(!output.open(QIODevice::WriteOnly)||output.write(bytes)!=bytes.size()||!output.commit()) return 781;
    qInfo()<<"E0 diagnostic written; operation failures"<<failures;
    return failures?782:0;
}
