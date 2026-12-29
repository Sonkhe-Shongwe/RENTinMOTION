#include "connected_client.h"

#include <QDateTime>
#include <QClipboard>
#include <QFile>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QUrlQuery>
#include <algorithm>

namespace {
const QRegularExpression bookingId(QStringLiteral("^[A-Za-z0-9-]{1,64}$"));
const QRegularExpression bearer(QStringLiteral("^[0-9a-f]{64}$"));
const QRegularExpression keyPattern(QStringLiteral("^[A-Za-z0-9_-]{43}$"));
const QRegularExpression publicSessionId(QStringLiteral("^[0-9a-f]{32}$"));
}

ConnectedClient::ConnectedClient(QObject *parent) : QObject(parent) {
    expiry_.setSingleShot(true);
    connect(&expiry_, &QTimer::timeout, this, [this] {
        clearSession();
        message_ = tr("The session expired. Sign in again.");
        failed_ = true;
        emit changed();
    });
}

QUrl ConnectedClient::verifiedOrigin(const QString &text) {
    QUrl origin(text.trimmed(), QUrl::StrictMode);
    if (!origin.isValid() || origin.host().isEmpty() || !origin.userInfo().isEmpty()
        || origin.hasQuery() || origin.hasFragment() || (!origin.path().isEmpty() && origin.path() != "/")
        || (origin.scheme() != "https" && !(origin.scheme() == "http" && origin.host() == "127.0.0.1"))) {
        return {};
    }
    origin.setPath({});
    return origin;
}

QString ConnectedClient::civilDate() const {
    return QDateTime::currentDateTimeUtc().addSecs(7200).date().toString(Qt::ISODate);
}

QUrl ConnectedClient::url(const QString &path) const {
    auto endpoint = origin_;
    endpoint.setPath(path);
    return endpoint;
}

void ConnectedClient::request(QUrl endpoint, const QByteArray &method, const QJsonObject &body, bool authorised, Response complete,
                              bool background) {
    if (!background) {
        busy_ = true;
        failed_ = false;
        message_.clear();
        emit changed();
    }
    QNetworkRequest request(endpoint);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    request.setTransferTimeout(12000);
    request.setRawHeader("Accept", "application/json");
    if (authorised) request.setRawHeader("Authorization", "Bearer " + token_);
    QNetworkReply *reply;
    if (method == "POST" || method == "PATCH") {
        request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
        const auto payload = QJsonDocument(body).toJson(QJsonDocument::Compact);
        reply = method == "POST" ? network_.post(request, payload) : network_.sendCustomRequest(request, method, payload);
    } else if (method == "DELETE") {
        reply = network_.deleteResource(request);
    } else {
        reply = network_.get(request);
    }
    connect(reply, &QNetworkReply::finished, this, [this, reply, authorised, background, complete = std::move(complete)] {
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto document = QJsonDocument::fromJson(reply->readAll());
        reply->deleteLater();
        if (!background && authorised && token_.isEmpty()) {
            finish(tr("The session expired. Sign in again."), true);
            return;
        }
        complete(status >= 200 && status < 300 && !document.isObject() ? 0 : status, document.object());
    });
}

void ConnectedClient::finish(const QString &message, bool failed) {
    busy_ = false;
    message_ = message;
    failed_ = failed;
    emit changed();
}

void ConnectedClient::clearSession() {
    expiry_.stop();
    token_.clear();
    displayName_.clear();
    role_.clear();
    bookings_.clear();
    vehicles_.clear();
    report_.clear();
    accounts_.clear();
    accountsQuery_.clear();
    accountSessions_.clear();
    accountSettings_.clear();
    moreAccounts_ = false;
    bookingQuery_.clear();
    page_ = pageCount_ = 1;
    total_ = 0;
}

bool ConnectedClient::accept(int status, const QJsonObject &body) {
    if (status >= 200 && status < 300) return true;
    if (status == 401 && signedIn()) {
        clearSession();
        finish(tr("The session ended. Sign in again."), true);
    } else if (status >= 300 && status < 400) {
        finish(tr("The service redirected the request. Check the configured origin."), true);
    } else if (status > 0 && body.value("message").isString()) {
        finish(body.value("message").toString(), true);
    } else {
        finish(tr("The connected service could not be reached. Check the origin and try again."), true);
    }
    return false;
}

void ConnectedClient::signIn(const QString &origin, const QString &email, const QString &credential, bool usePassword) {
    if (busy_ || signedIn()) return;
    origin_ = verifiedOrigin(origin);
    if (origin_.isEmpty() || email.trimmed().isEmpty() || email.size() > 254 ||
        (usePassword ? credential.isEmpty() || credential.size() > 256 : !keyPattern.match(credential).hasMatch())) {
        finish(tr("Check your service address, email and sign-in details. The service requires HTTPS, except on 127.0.0.1."), true);
        return;
    }
    request(url("/api/auth/token"), "POST", {{"email", email.trimmed()}, {usePassword ? "password" : "accessKey", credential}}, false,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            const auto session = body.value("session").toObject();
            const auto role = session.value("role").toString();
            const auto token = body.value("token").toString();
            const auto expires = QDateTime::fromString(session.value("expiresAt").toString(), Qt::ISODateWithMs);
            const auto left = QDateTime::currentDateTimeUtc().msecsTo(expires);
            if (body.value("tokenType").toString() != "Bearer" || !bearer.match(token).hasMatch() || !expires.isValid() || left <= 0) {
                finish(tr("The service returned an invalid session."), true);
                return;
            }
            token_ = token.toLatin1();
            if ((role != "administrator" && role != "rental_agent") || session.value("demo").toBool()) {
                request(url("/api/auth/logout"), "POST", {}, true, [this](int, const QJsonObject &) {
                    clearSession();
                    finish(tr("Sign in with an administrator or rental agent account."), true);
                });
                return;
            }
            role_ = role;
            displayName_ = session.value("displayName").toString();
            expiry_.start(int(std::min<qint64>(left, 7'200'000)));
            if (role_ == "administrator") fetchReport(30);
            else fetchBookings();
        });
}

void ConnectedClient::signOut() {
    if (!signedIn() || busy_) return;
    request(url("/api/auth/logout"), "POST", {}, true, [this](int status, const QJsonObject &) {
        clearSession();
        if (status == 200 || status == 401) finish(tr("Signed out."));
        else finish(tr("Signed out on this device. The service could not confirm revocation."), true);
    });
}

void ConnectedClient::loadBookings(const QString &search, const QString &status, int page) {
    queryBookings({{"q", search}, {"status", status}, {"sort", "pickup"}, {"order", "desc"}}, page);
}

void ConnectedClient::queryBookings(const QVariantMap &filters, int page) {
    if (!signedIn() || busy_) return;
    bookingQuery_.clear();
    for (const auto &field : {"q", "status", "vehicle", "length", "from", "through", "sort", "order"}) {
        const QString value = filters.value(QLatin1String(field)).toString().trimmed().left(120);
        if (!value.isEmpty()) bookingQuery_.addQueryItem(QLatin1String(field), value);
    }
    page_ = std::clamp(page, 1, 1'000'000);
    fetchBookings();
}

void ConnectedClient::fetchBookings(const QString &success) {
    auto query = bookingQuery_;
    query.addQueryItem("page", QString::number(page_));
    auto endpoint = url("/api/staff/bookings");
    endpoint.setQuery(query);
    request(endpoint, "GET", {}, true, [this, success](int status, const QJsonObject &body) {
        if (!accept(status, body)) { bookings_.clear(); emit changed(); return; }
        total_ = std::max(0, body.value("total").toInt());
        const int pageSize = std::max(1, body.value("pageSize").toInt());
        pageCount_ = std::max(1, total_ / pageSize + int(total_ % pageSize != 0));
        if (page_ > pageCount_) {
            page_ = pageCount_;
            fetchBookings(success);
            return;
        }
        bookings_ = body.value("bookings").toArray().toVariantList();
        finish(success);
    });
}

void ConnectedClient::loadFleet(int days) {
    if (!signedIn() || busy_) return;
    if (role_ == "administrator" && (days == 7 || days == 30 || days == 90)) fetchReport(days, true);
    else fetchFleet();
}

void ConnectedClient::fetchFleet(const QString &success) {
    request(url("/api/staff/fleet"), "GET", {}, true, [this, success](int status, const QJsonObject &body) {
        if (!accept(status, body)) { vehicles_.clear(); emit changed(); return; }
        vehicles_ = body.value("vehicles").toArray().toVariantList();
        finish(success);
    });
}

void ConnectedClient::loadReport(int days, const QString &vehicle) {
    if (busy_ || role_ != "administrator" || (days != 7 && days != 30 && days != 90)
        || (!vehicle.isEmpty() && !bookingId.match(vehicle).hasMatch())) return;
    fetchReport(days, false, {}, vehicle);
}

void ConnectedClient::fetchReport(int days, bool thenFleet, const QString &success, const QString &vehicle) {
    reportPeriod_ = days;
    auto endpoint = url("/api/staff/insights");
    QUrlQuery query;
    query.addQueryItem("days", QString::number(days));
    if (!vehicle.isEmpty()) query.addQueryItem("vehicle", vehicle);
    endpoint.setQuery(query);
    request(endpoint, "GET", {}, true, [this, thenFleet, success](int status, const QJsonObject &body) {
        if (!accept(status, body)) { report_.clear(); emit changed(); return; }
        report_ = body.toVariantMap();
        if (thenFleet) fetchFleet(success);
        else finish(success);
    });
}

void ConnectedClient::saveVehicle(const QString &id, int dailyRateCents, bool listed) {
    if (role_ != "administrator" || busy_ || !bookingId.match(id).hasMatch()) return;
    request(url("/api/staff/fleet/" + id), "PATCH", {{"dailyRateCents", dailyRateCents}, {"listed", listed}}, true,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            report_.clear();
            fetchReport(reportPeriod_, true, tr("Vehicle settings saved."));
        });
}

QUrl ConnectedClient::referencePhoto(const QString &name) const {
    static const auto references = [] {
        QHash<QString, QString> result;
        QFile coverage(":/approved-references/docs/design/VEHICLE_IMAGE_COVERAGE.tsv");
        if (!coverage.open(QIODevice::ReadOnly | QIODevice::Text)) return result;
        coverage.readLine();
        while (!coverage.atEnd()) {
            const auto fields = QString::fromUtf8(coverage.readLine()).trimmed().split('\t');
            if (fields.size() == 7) result.insert(fields[1] + " " + fields[2], fields[5]);
        }
        return result;
    }();
    const auto path = references.value(name);
    return path.isEmpty() ? QUrl{} : QUrl("qrc:/approved-references/" + path);
}

void ConnectedClient::changeBooking(const QString &id, const QString &action) {
    if (!signedIn() || busy_ || !bookingId.match(id).hasMatch() ||
        (action != "check-out" && action != "return" && action != "cancel")) return;
    request(url("/api/bookings/" + id + "/" + action), "POST", {}, true, [this, action](int status, const QJsonObject &body) {
        if (!accept(status, body)) return;
        const QString result = action == "check-out" ? tr("Vehicle checked out.")
            : action == "return" ? tr("Return recorded.") : tr("Reservation cancelled.");
        report_.clear();
        fetchBookings(result);
    });
}

void ConnectedClient::loadAccounts(const QString &search, int page) {
    if (busy_ || role_ != "administrator") return;
    accountsQuery_.clear();
    accountsQuery_.addQueryItem("q", search.trimmed().left(120));
    accountsQuery_.addQueryItem("page", QString::number(std::clamp(page, 1, 10'000)));
    fetchAccounts();
}

void ConnectedClient::fetchAccounts(const QString &success) {
    auto endpoint = url("/api/admin/accounts");
    endpoint.setQuery(accountsQuery_);
    request(endpoint, "GET", {}, true, [this, success](int status, const QJsonObject &body) {
        if (!accept(status, body)) return;
        accounts_ = body.value("accounts").toArray().toVariantList();
        moreAccounts_ = body.value("hasNext").toBool();
        finish(success);
    });
}

void ConnectedClient::createAccount(const QString &name, const QString &email, const QString &role) {
    if (busy_ || role_ != "administrator") return;
    request(url("/api/admin/accounts"), "POST", {{"displayName", name}, {"email", email}, {"role", role}}, true,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            const auto account = body.value("account").toObject();
            const auto recovery = body.value("recoveryCode").toString();
            emit accessKeyIssued(account.value("email").toString(),
                recovery.isEmpty() ? body.value("accessKey").toString() : recovery, false, !recovery.isEmpty());
            fetchAccounts(tr("Account created."));
        });
}

void ConnectedClient::changeAccount(const QString &id, const QString &name, const QString &role, bool enabled) {
    if (busy_ || role_ != "administrator" || !bookingId.match(id).hasMatch()) return;
    const auto found = std::find_if(accounts_.cbegin(), accounts_.cend(), [&](const QVariant &item) {
        return item.toMap().value("id").toString() == id;
    });
    if (found == accounts_.cend()) return;
    const auto previous = found->toMap();
    QJsonObject changes;
    if (name.trimmed() != previous.value("displayName").toString()) changes.insert("displayName", name.trimmed());
    if (role != previous.value("role").toString()) changes.insert("role", role);
    if (enabled != previous.value("enabled").toBool()) changes.insert("enabled", enabled);
    if (changes.isEmpty()) return;
    const bool renamed = changes.contains("displayName");
    const bool accessChanged = changes.contains("role") || changes.contains("enabled");
    request(url("/api/admin/accounts/" + id), "PATCH", changes, true,
        [this, id, renamed, accessChanged](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            if (accessChanged) accountSessions_.clear();
            if (renamed) {
                fetchAccounts(tr("Account updated."));
                return;
            }
            const auto account = body.value("account").toObject().toVariantMap();
            for (auto &item : accounts_) if (item.toMap().value("id").toString() == id) item = account;
            fetchAccountSessions(id, tr("Account updated."));
        });
}

void ConnectedClient::deleteAccount(const QString &id) {
    if (busy_ || role_ != "administrator" || !bookingId.match(id).hasMatch()) return;
    request(url("/api/admin/accounts/" + id), "DELETE", {}, true,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            accountSessions_.clear();
            fetchAccounts(tr("Account deleted."));
        });
}

void ConnectedClient::resetAccountKey(const QString &id, const QString &email) {
    if (busy_ || role_ != "administrator" || !bookingId.match(id).hasMatch()) return;
    request(url("/api/admin/accounts/" + id + "/reset"), "POST", {}, true,
        [this, id, email](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            const bool needsSignIn = body.value("signInAgain").toBool();
            const auto recovery = body.value("recoveryCode").toString();
            emit accessKeyIssued(email, recovery.isEmpty() ? body.value("accessKey").toString() : recovery,
                needsSignIn, !recovery.isEmpty());
            if (needsSignIn) {
                clearSession();
                finish(tr("Use the new access key to sign in again."));
            } else {
                accountSessions_.clear();
                fetchAccounts(tr("Access key issued."));
            }
        });
}

QString ConnectedClient::accountSessionsPath(const QString &id) const {
    if (id.isEmpty()) return "/api/auth/sessions";
    if (role_ == "administrator" && bookingId.match(id).hasMatch()) return "/api/admin/accounts/" + id + "/sessions";
    return {};
}

void ConnectedClient::loadAccountSessions(const QString &id) {
    if (!signedIn() || busy_ || accountSessionsPath(id).isEmpty()) return;
    accountSessions_.clear();
    fetchAccountSessions(id);
}

void ConnectedClient::fetchAccountSessions(const QString &id, const QString &success) {
    request(url(accountSessionsPath(id)), "GET", {}, true, [this, success](int status, const QJsonObject &body) {
        if (!accept(status, body)) return;
        accountSessions_ = body.value("sessions").toArray().toVariantList();
        finish(success);
    });
}

void ConnectedClient::endAccountSessions(const QString &id, const QString &sessionId) {
    const auto path = accountSessionsPath(id);
    if (!signedIn() || busy_ || path.isEmpty() || (!sessionId.isEmpty() && !publicSessionId.match(sessionId).hasMatch())) return;
    QJsonObject payload;
    if (!sessionId.isEmpty()) payload.insert("sessionId", sessionId);
    request(url(path), "POST", payload, true, [this, id](int status, const QJsonObject &body) {
        if (!accept(status, body)) return;
        fetchAccountSessions(id, body.value("revoked").toInt() > 0
            ? tr("Access ended for the selected sessions.") : tr("Those sessions have already ended."));
    });
}

void ConnectedClient::copyAccessKey(const QString &accessKey) const {
    if (keyPattern.match(accessKey).hasMatch()) QGuiApplication::clipboard()->setText(accessKey);
}

QString ConnectedClient::recoveryLink(const QString &code) const {
    if (origin_.isEmpty() || !keyPattern.match(code).hasMatch()) return {};
    auto page = url("/password");
    page.setFragment("code=" + code);
    return page.toString();
}

void ConnectedClient::copyRecoveryLink(const QString &code) const {
    const auto link = recoveryLink(code);
    if (!link.isEmpty()) QGuiApplication::clipboard()->setText(link);
}

void ConnectedClient::loadAccountSettings() {
    if (!signedIn() || busy_) return;
    request(url("/api/auth/settings"), "GET", {}, true, [this](int status, const QJsonObject &body) {
        if (!accept(status, body)) return;
        accountSettings_ = body.toVariantMap();
        ++identityRevision_;
        displayName_ = body.value("displayName").toString(displayName_);
        finish();
    });
}

void ConnectedClient::refreshIdentity() {
    if (!signedIn() || busy_ || identityPending_) return;
    identityPending_ = true;
    request(url("/api/auth/session"), "GET", {}, true,
        [this, token = token_, revision = identityRevision_](int status, const QJsonObject &body) {
            identityPending_ = false;
            if (status != 200 || token_ != token || revision != identityRevision_) return;
            const auto name = body.value("session").toObject().value("displayName").toString();
            if (name.isEmpty() || name == displayName_) return;
            displayName_ = name;
            emit changed();
        }, true);
}

void ConnectedClient::saveDisplayName(const QString &name) {
    if (!signedIn() || busy_) return;
    ++identityRevision_;
    request(url("/api/auth/settings"), "PATCH", {{"displayName", name}}, true,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            const auto name = body.value("displayName").toString();
            if (name.isEmpty()) {
                finish(tr("The service did not confirm the display name. Try again."), true);
                return;
            }
            displayName_ = name;
            finish(tr("Display name saved."));
        });
}

void ConnectedClient::saveAccountSettings(const QString &email, const QString &current, const QString &password) {
    if (!signedIn() || busy_) return;
    request(url("/api/auth/settings"), "POST", {{"email", email}, {"currentCredential", current}, {"newPassword", password}}, true,
        [this](int status, const QJsonObject &body) {
            if (!accept(status, body)) return;
            if (body.value("signInAgain").toBool()) {
                clearSession();
                finish(tr("Sign in again with your updated details."));
            } else {
                finish(tr("Your sign-in details are already up to date."));
            }
        });
}
