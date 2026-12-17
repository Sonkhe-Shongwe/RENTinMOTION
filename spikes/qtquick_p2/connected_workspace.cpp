#include "connected_workspace.h"

#include "connected_client.h"
#include "connected_version.h"
#include "motion_policy.h"
#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTest>
#include <algorithm>

QString connectedDesktopVersion() {
    return QStringLiteral(RIM_CONNECTED_VERSION);
}

namespace {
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
            && summary.value("bookedValueCents").toInt() == 1648000 && summary.value("returnedValueCents").toInt() == 1210000
            && client.report().value("queues").toMap().value("overdue").toMap().value("total").toInt() == 1;
    })) return 3;
    const QString capture = qEnvironmentVariable("RIM_SMOKE_CAPTURE");
    auto dashboard = window.findChild<QObject *>("administratorInsights");
    if (!dashboard) return 10;
    if (!capture.isEmpty()) {
        const auto quickWindow = qobject_cast<QQuickWindow *>(&window);
        if (!quickWindow || !expect("connected window exposed", [&] { return quickWindow->isExposed(); })
            || !quickWindow->grabWindow().save(capture, "PNG")) {
            qCritical() << "The connected review capture could not be produced.";
            return 9;
        }
        const auto wideSize = quickWindow->size();
        quickWindow->resize(650, 730);
        window.setProperty("section", "analytics");
        QTest::qWait(200);
        const auto compact = QFileInfo(capture).absolutePath() + '/' + QFileInfo(capture).completeBaseName() + "-compact.png";
        if (!quickWindow->grabWindow().save(compact, "PNG")) return 9;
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
    client.loadBookings(id, "all", 1);
    if (!expect("native reference search", [&] { return visible("reserved"); })) return 11;
    client.changeBooking(id, "check-out");
    if (!expect("native check-out refreshes the register", [&] { return visible("active"); })) return 5;
    client.changeBooking(id, "return");
    if (!expect("native return refreshes the register", [&] { return visible("returned"); })) return 6;
    client.loadFleet();
    if (!expect("fleet uses the shared online catalogue", [&] {
        return !client.busy() && !client.failed() && client.vehicles().size() == 6;
    })) return 7;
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
