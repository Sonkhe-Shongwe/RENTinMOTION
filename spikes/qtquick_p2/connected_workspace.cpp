#include "connected_workspace.h"

#include "connected_client.h"
#include "connected_version.h"
#include "motion_policy.h"
#include "src/application/rental_list_model.h"
#include <QAccessible>
#include <QDateTime>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJSValue>
#include <QKeyEvent>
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

bool clickReviewControl(QQuickWindow &window, QQuickItem *control) {
    if (!control || !control->isEnabled() || control->width() <= 0 || control->height() <= 0) return false;
    const auto point = control->mapToScene(QPointF(control->width() / 2, control->height() / 2)).toPoint();
    if (!QRect(QPoint(), window.size()).contains(point)) return false;
    QTest::mouseClick(&window, Qt::LeftButton, Qt::NoModifier, point);
    return true;
}

bool captureReview(QQuickWindow &window, const QString &path) {
    if (!QTest::qWaitFor([&] { return window.isExposed(); }, 10000)) {
        qCritical() << "Review window was not exposed for capture:" << path;
        return false;
    }
    QTest::qWait(180); // Let Qt Quick polish the layout after a native resize.
    if (window.grabWindow().save(path, "PNG")) return true;
    qCritical() << "Review window screenshot could not be saved:" << path;
    return false;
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
    const QString capture = qEnvironmentVariable("RIM_SMOKE_CAPTURE");
    auto *quickWindow = qobject_cast<QQuickWindow *>(&window);
    if (!quickWindow) return 10;
    const QString captureStem = QFileInfo(capture).absolutePath() + '/' + QFileInfo(capture).completeBaseName();
    const auto expect = [&](const QString &label, const auto &condition) {
        if (QTest::qWaitFor(condition, 15000)) return true;
        qCritical().noquote() << "Connected smoke failed:" << label;
        if (!capture.isEmpty() && quickWindow->isExposed())
            quickWindow->grabWindow().save(captureStem + "-failure.png", "PNG");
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
    if (!expect("rendered sign-in email field has an accessible name", [&] {
        auto *field = visibleControl(quickWindow->contentItem(), "connectedSignInEmail");
        auto *accessible = field ? QAccessible::queryAccessibleInterface(field) : nullptr;
        return accessible && accessible->text(QAccessible::Name) == QStringLiteral("Email address");
    })) return 2;
    if (!capture.isEmpty() && !captureRegisterSizes(*quickWindow, captureStem + "-sign-in", QSize(650, 720))) return 9;
    client.signIn(origin, qEnvironmentVariable("RIM_SMOKE_EMAIL"), qEnvironmentVariable("RIM_SMOKE_ACCESS_KEY"));
    if (!expect("administrator sees the operational overview", [&] {
        const auto summary = client.report().value("summary").toMap();
        return client.signedIn() && !client.busy() && window.property("showingIntelligence").toBool()
            && window.property("section").toString() == "overview"
            && summary.value("bookedValueCents").toInt() == 1648000 && summary.value("returnedValueCents").toInt() == 1210000
            && client.report().value("queues").toMap().value("overdue").toMap().value("total").toInt() == 1;
    })) return 3;
    auto dashboard = window.findChild<QObject *>("administratorInsights");
    if (!dashboard) return 10;
    if (!expect("workspace signatures and the South African clock fit the overview", [&] {
        auto *content = quickWindow->contentItem();
        auto *header = visibleControl(content, "connectedHeaderSignature");
        auto *sidebar = visibleControl(content, "connectedSidebarSignature");
        auto *title = visibleControl(content, "connectedPageHeading");
        auto *refresh = visibleControl(content, "connectedRefreshPage");
        auto *clock = visibleControl(content, "editorialSidebarClock");
        auto *identity = visibleControl(content, "connectedRailIdentity");
        if (!header || !sidebar || !title || !refresh || !clock || !identity) return false;
        const auto bounds = [](QQuickItem *item) {
            return item->mapRectToScene(QRectF(0, 0, item->width(), item->height()));
        };
        const auto now = QDateTime::currentDateTimeUtc().addSecs(7200);
        return header->property("assetReady").toBool() && sidebar->property("assetReady").toBool()
            && bounds(title).right() <= bounds(header).left() && bounds(header).right() <= bounds(refresh).left()
            && bounds(sidebar).bottom() <= bounds(clock).top() && bounds(clock).bottom() <= bounds(identity).top()
            && clock->property("clockTime").toString() == now.toString("hh:mm")
            && clock->property("displayDate").toDateTime().date() == now.date();
    })) return 23;
    if (!capture.isEmpty() && !captureRegisterSizes(*quickWindow, captureStem, QSize(650, 720))) {
        qCritical() << "The connected review capture could not be produced.";
        return 9;
    }
    auto *analyticsNavigation = visibleControl(quickWindow->contentItem(), "connectedNavAnalytics");
    if (!analyticsNavigation || !QMetaObject::invokeMethod(analyticsNavigation, "clicked")) return 10;
    if (!expect("analytics opens a separate period comparison and vehicle ranking", [&] {
        return window.property("section").toString() == "analytics" && window.property("chartIntervalCount").toInt() == 5
            && window.property("rankedVehicleCount").toInt() == 6 && window.property("chartPlotWidth").toReal() >= 220
            && client.report().value("previous").toMap().value("intervals").toList().size() == 5;
    })) return 10;
    if (!capture.isEmpty() && !captureRegisterSizes(*quickWindow, captureStem + "-analytics", QSize(650, 720))) return 9;
    if (!QMetaObject::invokeMethod(dashboard, "vehicleRequested", Q_ARG(QString, QStringLiteral("C005")))) return 22;
    if (!expect("the Windows vehicle filter updates the shared report", [&] {
        return !client.busy() && !client.failed() && client.report().value("vehicle").toString() == "C005"
            && window.property("rankedVehicleCount").toInt() == 1;
    })) return 22;
    const int shortContracts = client.report().value("contracts").toMap().value("lengths").toMap().value("short").toInt();
    if (shortContracts < 1 || !QMetaObject::invokeMethod(dashboard, "openLength", Q_ARG(QVariant, QVariant("short")))) return 22;
    if (!expect("the Windows duration drill-down retains vehicle and contract length", [&] {
        const auto rows = client.bookings();
        return !client.busy() && !client.failed() && window.property("showingRegister").toBool() && client.total() == shortContracts
            && std::all_of(rows.cbegin(), rows.cend(), [](const QVariant &booking) {
                return booking.toMap().value("vehicleId").toString() == "C005";
            });
    })) return 22;
    if (!QMetaObject::invokeMethod(analyticsNavigation, "clicked")
        || !expect("return to the selected vehicle analysis", [&] { return !client.busy() && !client.failed(); })
        || !QMetaObject::invokeMethod(dashboard, "vehicleRequested", Q_ARG(QString, QString()))) return 22;
    if (!expect("clear the analytical vehicle filter", [&] {
        return !client.busy() && !client.failed() && client.report().value("vehicle").toString().isEmpty()
            && window.property("rankedVehicleCount").toInt() == 6;
    })) return 22;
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
    auto *bookingSearch = visibleControl(quickWindow->contentItem(), "connectedBookingSearch");
    if (!bookingSearch || !bookingSearch->setProperty("text", id)) return 11;
    bookingSearch->forceActiveFocus(Qt::TabFocusReason);
    QTest::keyClick(quickWindow, Qt::Key_Return);
    if (!expect("native reference search", [&] { return visible("reserved"); })) return 11;
    const auto clickControl = [&](const QString &name) {
        QQuickItem *control = nullptr;
        if (!expect("control available: " + name, [&] {
            control = visibleControl(quickWindow->contentItem(), name);
            return control && control->isEnabled() && control->width() > 0;
        })) return false;
        return clickReviewControl(*quickWindow, control);
    };
    if (!clickControl("connectedCheckOutBooking") || !clickControl("connectedConfirmBookingAction")) return 5;
    if (!expect("native check-out refreshes the register", [&] { return visible("active"); })) return 5;
    if (!clickControl("connectedReturnBooking") || !clickControl("connectedConfirmBookingAction")) return 6;
    if (!expect("native return refreshes the register", [&] { return visible("returned"); })) return 6;
    auto *connectedWindow = qobject_cast<QQuickWindow *>(&window);
    if (!clickControl("connectedNavFleet")) return 7;
    if (!expect("fleet uses the shared online catalogue", [&] {
        return window.property("section").toString() == "fleet"
            && !client.busy() && !client.failed() && client.vehicles().size() == 6;
    })) return 7;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-fleet", QSize(650, 720),
                                                    "connectedFleetInspector")) return 9;
    if (!clickControl("connectedFleetRow_C005")) return 12;
    auto *rate = visibleControl(quickWindow->contentItem(), "connectedDailyRate");
    if (!rate || !rate->setProperty("text", QStringLiteral("320.00")) || !clickControl("connectedSaveVehicle")) return 12;
    if (!expect("administrator daily rate update appears in refreshed fleet", [&] {
        const auto items = client.vehicles();
        return !client.busy() && !client.failed() && std::any_of(items.cbegin(), items.cend(), [](const QVariant &value) {
            const auto row = value.toMap();
            return row.value("id").toString() == "C005" && row.value("dailyRateCents").toInt() == 32000;
        });
    })) return 12;
    auto *accountsNavigation = visibleControl(connectedWindow->contentItem(), "connectedNavAccounts");
    auto *bookingsNavigation = visibleControl(connectedWindow->contentItem(), "connectedNavBookings");
    if (!accountsNavigation || !bookingsNavigation) return 15;
    bookingsNavigation->forceActiveFocus(Qt::TabFocusReason);
    QTest::keyClick(connectedWindow, Qt::Key_Down);
    if (!expect("keyboard focus moves across the Operations and Account groups", [&] { return accountsNavigation->hasActiveFocus(); })) return 15;
    QTest::keyClick(connectedWindow, Qt::Key_Up);
    if (!expect("keyboard focus returns to the last Operations item", [&] { return bookingsNavigation->hasActiveFocus(); })) return 15;
    if (!QMetaObject::invokeMethod(accountsNavigation, "clicked")) return 15;
    QQuickItem *ownAccount = nullptr;
    if (!expect("administrator opens the native account register", [&] {
        ownAccount = visibleControl(connectedWindow->contentItem(), "connectedAccountRow_review-admin");
        return window.property("section").toString() == "accounts" && !client.busy() && client.accounts().size() == 4 && ownAccount;
    })) return 15;
    if (!QMetaObject::invokeMethod(ownAccount, "clicked")) return 16;
    if (!expect("administrator sees their current Windows session", [&] {
        const auto sessions = client.accountSessions();
        return !client.busy() && std::any_of(sessions.cbegin(), sessions.cend(), [](const QVariant &value) {
            const auto session = value.toMap();
            return session.value("current").toBool() && session.value("channel").toString() == "desktop";
        });
    })) return 16;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-accounts", QSize(650, 720))) return 9;
    bool issued = false;
    auto issuance = QObject::connect(&client, &ConnectedClient::accessKeyIssued, &window,
        [&](const QString &email, const QString &key, bool signInAgain) {
            issued = email == "merle@rentinmotion.invalid" && key.size() == 43 && !signInAgain;
        });
    client.createAccount("Merle Daniels", "merle@rentinmotion.invalid", "rental_agent");
    if (!expect("native account creation issues a key and refreshes the register", [&] {
        return !client.busy() && !client.failed() && issued && client.accounts().size() == 5;
    })) { QObject::disconnect(issuance); return 17; }
    QObject::disconnect(issuance);
    auto *keyDialog = window.findChild<QObject *>("connectedIssuedKeyDialog");
    if (!keyDialog || !keyDialog->property("visible").toBool() || !QMetaObject::invokeMethod(keyDialog, "close")) return 17;
    QString newAccountId;
    for (const auto &item : client.accounts()) {
        const auto account = item.toMap();
        if (account.value("email").toString() == "merle@rentinmotion.invalid") newAccountId = account.value("id").toString();
    }
    auto *newAccountRow = visibleControl(connectedWindow->contentItem(), "connectedAccountRow_" + newAccountId);
    if (newAccountId.isEmpty() || !newAccountRow || !QMetaObject::invokeMethod(newAccountRow, "clicked")) return 24;
    auto *editName = visibleControl(connectedWindow->contentItem(), "connectedEditAccountName");
    auto *saveAccount = visibleControl(connectedWindow->contentItem(), "connectedSaveManagedAccount");
    if (!editName || !saveAccount || !expect("the created account is ready to edit", [&] { return !client.busy(); })
        || !editName->setProperty("text", QStringLiteral("Merle Maseko")) || !saveAccount->isEnabled()
        || !QMetaObject::invokeMethod(saveAccount, "clicked")) return 24;
    if (!expect("the administrator saves the account name", [&] {
        const auto accounts = client.accounts();
        return !client.busy() && !client.failed() && std::any_of(accounts.cbegin(), accounts.cend(), [&](const QVariant &item) {
            const auto row = item.toMap();
            return row.value("id").toString() == newAccountId && row.value("displayName").toString() == "Merle Maseko";
        });
    })) return 24;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-managed-account", QSize(650, 720))) return 9;
    auto *deleteAccount = visibleControl(connectedWindow->contentItem(), "connectedDeleteAccount");
    if (!deleteAccount || !QMetaObject::invokeMethod(deleteAccount, "clicked")) return 25;
    auto *confirmDelete = visibleControl(connectedWindow->contentItem(), "connectedConfirmDeleteAccount");
    if (!confirmDelete || !confirmDelete->isEnabled() || !QMetaObject::invokeMethod(confirmDelete, "clicked")) return 25;
    if (!expect("the administrator deletes the confirmed account", [&] {
        const auto accounts = client.accounts();
        return !client.busy() && !client.failed() && accounts.size() == 4
            && std::none_of(accounts.cbegin(), accounts.cend(), [&](const QVariant &item) {
                return item.toMap().value("id").toString() == newAccountId;
            });
    })) return 25;
    auto *settingsNavigation = visibleControl(connectedWindow->contentItem(), "connectedNavMy account");
    if (!settingsNavigation || !QMetaObject::invokeMethod(settingsNavigation, "clicked")) return 19;
    if (!expect("the personal account panel shows the signed-in identity and one session action", [&] {
        auto *identity = visibleControl(connectedWindow->contentItem(), "connectedAccountIdentity");
        return !client.busy() && identity && identity->property("text").toString() == client.displayName()
            && !visibleControl(connectedWindow->contentItem(), "connectedDisplayName")
            && visibleControl(connectedWindow->contentItem(), "connectedManageSessions")
            && visibleControl(connectedWindow->contentItem(), "connectedAccountSignOut");
    })) return 19;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-my-account", QSize(650, 720))) return 9;
    auto *manageSessions = visibleControl(connectedWindow->contentItem(), "connectedManageSessions");
    if (!manageSessions || !QMetaObject::invokeMethod(manageSessions, "clicked")) return 19;
    if (!expect("Manage sessions opens the administrator's personal sessions", [&] {
        const auto sessions = client.accountSessions();
        return window.property("section").toString() == "sessions" && !client.busy() && !client.failed()
            && std::any_of(sessions.cbegin(), sessions.cend(), [](const QVariant &value) {
                return value.toMap().value("current").toBool();
            });
    })) return 19;
    if (!capture.isEmpty() && !captureRegisterSizes(*quickWindow, captureStem + "-sessions", QSize(650, 720))) return 9;
    if (!QMetaObject::invokeMethod(settingsNavigation, "clicked")) return 19;
    auto *settingsAction = visibleControl(connectedWindow->contentItem(), "connectedOpenAccountSettings");
    if (!expect("the administrator opens sign-in settings", [&] {
        return settingsAction && settingsAction->isEnabled() && !client.failed()
            && !client.accountSettings().value("email").toString().isEmpty();
    }) || !QMetaObject::invokeMethod(settingsAction, "clicked")) return 19;
    const auto newName = qEnvironmentVariable("RIM_SMOKE_DISPLAY_NAME");
    auto *nameField = visibleControl(connectedWindow->contentItem(), "connectedDisplayName");
    auto *saveName = visibleControl(connectedWindow->contentItem(), "connectedSaveDisplayName");
    {
        ConnectedClient peer;
        peer.signIn(origin, qEnvironmentVariable("RIM_SMOKE_EMAIL"), qEnvironmentVariable("RIM_SMOKE_ACCESS_KEY"));
        if (!expect("a second session signs in for the identity check", [&] {
            return peer.signedIn() && !peer.busy();
        })) return 21;
        const QString remoteName = QStringLiteral("Lindiwe Maseko");
        peer.saveDisplayName(remoteName);
        auto *identityName = visibleControl(connectedWindow->contentItem(), "connectedAccountIdentity");
        if (!QTest::qWaitFor([&] {
            return client.signedIn() && client.displayName() == remoteName && identityName && nameField
                && identityName->property("text").toString() == remoteName
                && nameField->property("text").toString() == remoteName;
        }, 35000)) {
            qCritical() << "The signed-in Windows identity did not update after a remote name change.";
            return 21;
        }
        peer.signOut();
        if (!expect("the second session signs out", [&] { return !peer.signedIn() && !peer.busy(); })) return 21;
    }
    if (newName.isEmpty() || !nameField || !saveName || nameField->property("text").toString() != client.displayName()
        || !nameField->setProperty("text", newName) || !saveName->isEnabled()
        || !QMetaObject::invokeMethod(saveName, "clicked")) return 21;
    if (!expect("the native Profile saves the display name without ending the session", [&] {
        return client.signedIn() && !client.busy() && !client.failed() && client.displayName() == newName;
    })) return 21;
    if (!capture.isEmpty() && !captureRegisterSizes(*connectedWindow, captureStem + "-settings", QSize(650, 720))) return 9;
    const auto password = qEnvironmentVariable("RIM_SMOKE_ADMIN_PASSWORD");
    auto *newPassword = visibleControl(connectedWindow->contentItem(), "connectedNewPassword");
    auto *current = visibleControl(connectedWindow->contentItem(), "connectedCurrentCredential");
    auto *confirmation = visibleControl(connectedWindow->contentItem(), "connectedConfirmPassword");
    auto *strength = visibleControl(connectedWindow->contentItem(), "connectedPasswordStrength");
    auto *saveCredentials = visibleControl(connectedWindow->contentItem(), "connectedSaveCredentials");
    if (!newPassword || !current || !confirmation || !strength || !saveCredentials) return 20;
    const auto entersPassword = [&](const QString &value) {
        return newPassword->setProperty("text", value) && confirmation->setProperty("text", value);
    };
    if (!current->setProperty("text", qEnvironmentVariable("RIM_SMOKE_ACCESS_KEY"))
        || !entersPassword("Mint?5Sky") || saveCredentials->isEnabled()
        || strength->property("text").toString() != "Password strength: Weak"
        || !entersPassword("Lavender under five copper roofs")
        || strength->property("text").toString() != "Password strength: Strong"
        || !entersPassword(password) || !saveCredentials->isEnabled()
        || strength->property("text").toString() != "Password strength: Medium"
        || !QMetaObject::invokeMethod(saveCredentials, "clicked")) {
        qCritical() << "Windows password minimum, meter, or save action failed.";
        return 20;
    }
    if (!expect("Windows password enrollment revokes the existing session", [&] {
        return !client.signedIn() && !client.busy() && !client.failed();
    })) return 20;
    const auto submitPassword = [&](const QString &email, const QString &secret) {
        auto *emailField = visibleControl(quickWindow->contentItem(), "connectedSignInEmail");
        auto *secretField = visibleControl(quickWindow->contentItem(), "connectedSignInSecret");
        if (!emailField || !secretField || !secretField->setProperty("text", secret)) return false;
        emailField->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(quickWindow, Qt::Key_A, Qt::ControlModifier);
        for (const auto character : email) {
            QKeyEvent input(QEvent::KeyPress, 0, Qt::NoModifier, QString(character));
            QCoreApplication::sendEvent(quickWindow, &input);
        }
        return emailField->property("text").toString() == email && clickControl("connectedSubmitSignIn");
    };
    const auto adminEmail = qEnvironmentVariable("RIM_SMOKE_EMAIL");
    if (!submitPassword(adminEmail, "Incorrect review password") || !expect("Windows rejects an incorrect password", [&] {
        return !client.signedIn() && !client.busy() && client.failed() && client.message().contains("incorrect");
    })) return 20;
    if (!submitPassword(adminEmail, password)) return 20;
    if (!expect("Windows accepts the administrator password", [&] {
        return client.signedIn() && !client.busy() && !client.failed() && client.role() == "administrator"
            && client.displayName() == newName;
    })) return 20;
    settingsNavigation = visibleControl(connectedWindow->contentItem(), "connectedNavMy account");
    if (!settingsNavigation || !QMetaObject::invokeMethod(settingsNavigation, "clicked")) return 8;
    auto *signOutAction = visibleControl(connectedWindow->contentItem(), "connectedAccountSignOut");
    if (!expect("the personal sign-out action is available", [&] {
        return signOutAction && signOutAction->isEnabled();
    }) || !QMetaObject::invokeMethod(signOutAction, "clicked")) return 8;
    if (!expect("sign-out clears the native workspace", [&] {
        return !client.signedIn() && !client.busy() && !client.failed() && client.bookings().isEmpty();
    })) return 8;
    if (!submitPassword(qEnvironmentVariable("RIM_SMOKE_AGENT_EMAIL"), qEnvironmentVariable("RIM_SMOKE_AGENT_PASSWORD"))) return 13;
    if (!expect("rental agent has operational access without administrator reports", [&] {
        return !client.busy() && client.role() == "rental_agent" && client.report().isEmpty()
            && window.property("showingRegister").toBool() && !window.property("showingIntelligence").toBool();
    })) return 13;
    if (visibleControl(connectedWindow->contentItem(), "connectedNavAccounts")) return 18;
    if (!capture.isEmpty() && !captureRegisterSizes(*quickWindow, captureStem + "-agent-bookings", QSize(650, 720))) return 9;
    auto *sessionsNavigation = visibleControl(connectedWindow->contentItem(), "connectedNavSessions");
    if (!sessionsNavigation || !QMetaObject::invokeMethod(sessionsNavigation, "clicked")) return 18;
    if (!expect("rental agent manages their own sessions", [&] {
        return window.property("section").toString() == "sessions" && !client.busy() && !client.accountSessions().isEmpty();
    })) return 18;
    client.signOut();
    if (!expect("rental agent logs out", [&] { return !client.busy() && !client.signedIn(); })) return 14;
    qInfo() << "Connected analytics, native drill-down, checkout, return, fleet edit and staff role boundaries verified";
    return 0;
}
}

int verifyOfflineParity(QQuickWindow &window, RentalListModel &rentals) {
    const auto navigate = [&](const char *name) {
        return clickReviewControl(window, visibleControl(window.contentItem(), QString::fromLatin1(name)));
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

int runConnectedWorkspace(QGuiApplication &app, bool smoke, bool ownerReview) {
    QQuickStyle::setStyle("Basic");
    ConnectedClient client;
    MotionPolicy motion;
    motion.refreshFromSystem();
    app.installNativeEventFilter(&motion);
    QQmlApplicationEngine engine;
    const QString productionOrigin = QStringLiteral("https://rentinmotion-connected.sonkheshongwe.workers.dev");
    const QString defaultOrigin = ownerReview ? QStringLiteral("http://127.0.0.1:8788") : productionOrigin;
    const QString origin = qEnvironmentVariable("RIM_CONNECTED_ORIGIN", defaultOrigin);
    auto *context = engine.rootContext();
    context->setContextProperty("connectedClient", &client);
    context->setContextProperty("connectedDefaultOrigin", origin);
    context->setContextProperty("r2FontTrialFamily", QString());
    context->setContextProperty("motionPolicy", &motion);
    engine.loadFromModule("RentalStudioSpike", "ConnectedWorkspace");
    if (engine.rootObjects().isEmpty()) return 1;
    const int result = smoke ? connectedSmoke(client, *engine.rootObjects().front(), origin) : app.exec();
    app.removeNativeEventFilter(&motion);
    return result;
}
