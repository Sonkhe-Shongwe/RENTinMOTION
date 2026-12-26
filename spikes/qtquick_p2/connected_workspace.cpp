#include "connected_workspace.h"

#include "connected_client.h"
#include "connected_version.h"
#include "motion_policy.h"
#include "src/application/rental_list_model.h"
#include <QFileInfo>
#include <QGuiApplication>
#include <QJSValue>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTest>
#include <algorithm>

QString connectedDesktopVersion() {
    return QStringLiteral(RIM_CONNECTED_VERSION);
}

namespace {
QQuickItem *visibleControl(QQuickItem *item, const QString &name) {
    if (item->objectName() == name && item->isVisible()) return item;
    for (auto *child : item->childItems()) {
        if (auto *result = visibleControl(child, name)) return result;
    }
    return nullptr;
}

bool captureReview(QQuickWindow &window, const QString &path) {
    if (!QTest::qWaitFor([&] { return window.isExposed(); }, 10000)) return false;
    QTest::qWait(180); // Let Qt Quick polish the layout after a native resize.
    return window.grabWindow().save(path, "PNG");
}

bool captureRegisterSizes(QQuickWindow &window, const QString &stem, const QSize &compact,
                          const QString &compactInspector = {}) {
    const QSize standard = window.size();
    if (!captureReview(window, stem + ".png")) return false;
    window.showMaximized();
    const bool maximised = QTest::qWaitFor([&] {
        return window.windowState() == Qt::WindowMaximized;
    }, 4000) && captureReview(window, stem + "-maximised.png");
    window.showNormal();
    if (!QTest::qWaitFor([&] { return window.windowState() == Qt::WindowNoState; }, 4000)) return false;
    window.resize(compact);
    const bool compactCaptured = QTest::qWaitFor([&] {
        return window.size() == compact;
    }, 4000) && captureReview(window, stem + "-compact.png");
    const auto *inspector = compactInspector.isEmpty() ? nullptr : visibleControl(window.contentItem(), compactInspector);
    const bool inspectorFits = compactInspector.isEmpty() || (inspector && inspector->height() >= 100
        && inspector->mapToScene(QPointF(0, inspector->height())).y() <= compact.height());
    if (!inspectorFits) qCritical() << "Compact register inspector does not fit:" << compactInspector;
    window.resize(standard);
    return maximised && compactCaptured && inspectorFits;
}

int connectedSmoke(ConnectedClient &client, QObject &window, const QString &origin) {
    const auto expect = [](const QString &label, const auto &condition) {
        if (QTest::qWaitFor(condition, 15000)) return true;
        qCritical().noquote() << "Connected smoke failed:" << label;
        return false;
    };
    const QString id = qEnvironmentVariable("RIM_SMOKE_BOOKING_ID");
    if (ConnectedClient::verifiedOrigin(origin).host() != "127.0.0.1" || id.isEmpty()
        || !ConnectedClient::verifiedOrigin("http://example.invalid").isEmpty()
        || !ConnectedClient::verifiedOrigin("https://staff@example.invalid").isEmpty()
        || !ConnectedClient::verifiedOrigin("https://example.invalid/api").isEmpty()) {
        qCritical() << "Connected smoke requires an isolated loopback Worker and a booking.";
        return 2;
    }
    client.signIn(origin, qEnvironmentVariable("RIM_SMOKE_EMAIL"), qEnvironmentVariable("RIM_SMOKE_ACCESS_KEY"));
    if (!expect("administrator sees shared analytics", [&] {
        const auto summary = client.report().value("summary").toMap();
        return client.signedIn() && !client.busy() && window.property("showingIntelligence").toBool()
            && window.property("chartIntervalCount").toInt() == 5 && window.property("rankedVehicleCount").toInt() == 6
            && window.property("chartPlotWidth").toReal() >= 220
            && summary.value("bookedValueCents").toInt() == 1648000 && summary.value("returnedValueCents").toInt() == 1210000
            && client.report().value("queues").toMap().value("overdue").toMap().value("total").toInt() == 1;
    })) return 3;
    const QString capture = qEnvironmentVariable("RIM_SMOKE_CAPTURE");
    const QString captureStem = QFileInfo(capture).absolutePath() + '/' + QFileInfo(capture).completeBaseName();
    auto dashboard = window.findChild<QObject *>("administratorInsights");
    if (!dashboard) return 10;
    if (!capture.isEmpty()) {
        const auto quickWindow = qobject_cast<QQuickWindow *>(&window);
        if (!quickWindow || !captureRegisterSizes(*quickWindow, captureStem, QSize(650, 720))) {
            qCritical() << "The connected review capture could not be produced.";
            return 9;
        }
        const auto wideSize = quickWindow->size();
        quickWindow->resize(650, 820);
        window.setProperty("section", "analytics");
        QTest::qWait(200);
        const auto compact = captureStem + "-analytics-compact.png";
        if (window.property("chartPlotWidth").toReal() < 220 || !quickWindow->grabWindow().save(compact, "PNG")) return 9;
        quickWindow->resize(wideSize);
        window.setProperty("section", "overview");
    }
    if (!QMetaObject::invokeMethod(dashboard, "openTrendRecord")) return 10;
    const auto visible = [&](const QString &status) {
        return !client.busy() && !client.failed() && window.property("visibleBookingCount").toInt() == 1
            && window.property("showingRegister").toBool() && window.property("selectedStatus").toString() == status
            && client.bookings().front().toMap().value("id").toString() == id;
    };
    if (!expect("chart drill-down reaches the web booking in native QML", [&] {
        return visible("reserved") && window.property("currentFilter").toString() == "booked"
            && !window.property("activeBookingFrom").toString().isEmpty() && window.property("activeBookingThrough").toString() == client.civilDate();
    })) return 4;
    if (!capture.isEmpty()) {
        const auto quickWindow = qobject_cast<QQuickWindow *>(&window);
        QTest::qWait(160);
        if (!quickWindow || !captureRegisterSizes(*quickWindow, captureStem + "-bookings", QSize(650, 720),
                                                  "connectedBookingInspector")) return 9;
    }
    client.loadBookings(id, "all", 1);
    if (!expect("native reference search", [&] { return visible("reserved"); })) return 11;
    client.changeBooking(id, "check-out");
    if (!expect("native check-out refreshes the register", [&] { return visible("active"); })) return 5;
    client.changeBooking(id, "return");
    if (!expect("native return refreshes the register", [&] { return visible("returned"); })) return 6;
    auto *connectedWindow = qobject_cast<QQuickWindow *>(&window);
    auto *fleetNavigation = connectedWindow ? visibleControl(connectedWindow->contentItem(), "connectedNavFleet") : nullptr;
    if (!fleetNavigation || !QMetaObject::invokeMethod(fleetNavigation, "clicked")) return 7;
    if (!expect("fleet uses the shared online catalogue", [&] {
        return window.property("section").toString() == "fleet"
            && !client.busy() && !client.failed() && client.vehicles().size() == 6;
    })) return 7;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-fleet", QSize(650, 720),
                                                    "connectedFleetInspector")) return 9;
    client.saveVehicle("C005", 32000, true);
    if (!expect("administrator daily rate update appears in refreshed fleet", [&] {
        const auto items = client.vehicles();
        return !client.busy() && !client.failed() && std::any_of(items.cbegin(), items.cend(), [](const QVariant &value) {
            const auto row = value.toMap();
            return row.value("id").toString() == "C005" && row.value("dailyRateCents").toInt() == 32000;
        });
    })) return 12;
    client.signOut();
    if (!expect("sign-out clears the native workspace", [&] {
        return !client.signedIn() && !client.busy() && !client.failed() && client.bookings().isEmpty();
    })) return 8;
    client.signIn(origin, qEnvironmentVariable("RIM_SMOKE_AGENT_EMAIL"), qEnvironmentVariable("RIM_SMOKE_AGENT_KEY"));
    if (!expect("rental agent has operational access without administrator reports", [&] {
        return !client.busy() && client.role() == "rental_agent" && client.report().isEmpty()
            && window.property("showingRegister").toBool() && !window.property("showingIntelligence").toBool();
    })) return 13;
    client.signOut();
    if (!expect("rental agent logs out", [&] { return !client.busy() && !client.signedIn(); })) return 14;
    qInfo() << "Connected analytics, native drill-down, checkout, return, fleet edit and staff role boundaries verified";
    return 0;
}
}

int verifyOfflineParity(QQuickWindow &window, RentalListModel &rentals) {
    const auto navigate = [&](const char *name) {
        auto *control = visibleControl(window.contentItem(), QString::fromLatin1(name));
        return control && QMetaObject::invokeMethod(control, "clicked");
    };
    const auto workspace = [&] { return window.property("workspace").toInt(); };
    auto *analytics = window.findChild<QObject *>("offlineAnalytics");
    const auto captureBase = qEnvironmentVariable("RIM_OFFLINE_SMOKE_CAPTURE");
    if (!captureBase.isEmpty()) {
        window.resize(1280, 820);
        QTest::qWait(220);
        if (!captureRegisterSizes(window, captureBase + "-overview", QSize(1024, 700))) return 2;
    }
    const bool opened = analytics && navigate("workspaceNavAnalytics");
    if (!opened || !QTest::qWaitFor([&] {
        return workspace() == 4 && analytics->property("plottedIntervals").toInt() == 13
            && analytics->property("plotWidth").toReal() >= 220;
    }, 5000)) {
        qCritical() << "Offline analytics did not open or load its 90-day chart:"
                    << opened << workspace() << (analytics ? analytics->property("plottedIntervals").toInt() : -1);
        return 3;
    }
    const auto reportProperty = analytics->property("report");
    const auto report = reportProperty.typeId() == qMetaTypeId<QJSValue>()
        ? reportProperty.value<QJSValue>().toVariant().toMap() : reportProperty.toMap();
    const auto totals = report.value("summary").toMap();
    if (totals.value("registered").toInt() <= 0 || totals.value("available").toInt() <= 0
        || !report.value("queues").toMap().contains("overdue")) return 4;
    if (!captureBase.isEmpty()) {
        QTest::qWait(240);
        if (!captureRegisterSizes(window, captureBase + "-analytics", QSize(1024, 700))) return 5;
    }
    if (!QMetaObject::invokeMethod(analytics, "openTrendRecord") || workspace() != 2 || rentals.insightScope().isEmpty()) return 6;
    const int intervalCount = rentals.count();
    rentals.setInsightScope({}, {}, {});
    if (!rentals.insightScope().isEmpty() || rentals.count() < intervalCount) return 7;
    if (!captureBase.isEmpty() && !captureRegisterSizes(window, captureBase + "-rentals", QSize(1024, 700))) return 8;
    if (!navigate("workspaceNavFleet") || workspace() != 1) return 7;
    if (!captureBase.isEmpty() && !captureRegisterSizes(window, captureBase + "-fleet", QSize(1024, 700))) return 8;
    qInfo() << "Offline overview, fleet, local analytics and scoped rental drill-down verified without a service";
    return 0;
}

int runConnectedWorkspace(QGuiApplication &app, bool smoke) {
    QQuickStyle::setStyle("Basic");
    ConnectedClient client;
    MotionPolicy motion;
    motion.refreshFromSystem();
    app.installNativeEventFilter(&motion);
    QQmlApplicationEngine engine;
    const QString origin = qEnvironmentVariable("RIM_CONNECTED_ORIGIN");
    auto *context = engine.rootContext();
    context->setContextProperty("connectedClient", &client);
    context->setContextProperty("connectedVersion", connectedDesktopVersion());
    context->setContextProperty("connectedDefaultOrigin", origin);
    context->setContextProperty("r2FontTrialFamily", QString());
    context->setContextProperty("motionPolicy", &motion);
    engine.loadFromModule("RentalStudioSpike", "ConnectedWorkspace");
    if (engine.rootObjects().isEmpty()) return 1;
    const int result = smoke ? connectedSmoke(client, *engine.rootObjects().front(), origin) : app.exec();
    app.removeNativeEventFilter(&motion);
    return result;
}
