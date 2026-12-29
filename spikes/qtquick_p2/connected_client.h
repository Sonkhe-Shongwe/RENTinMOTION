#pragma once

#include <QNetworkAccessManager>
#include <QJsonObject>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QUrlQuery>
#include <QVariantList>
#include <functional>

class ConnectedClient final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool signedIn READ signedIn NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString displayName READ displayName NOTIFY changed)
    Q_PROPERTY(QString role READ role NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(bool failed READ failed NOTIFY changed)
    Q_PROPERTY(QVariantList bookings READ bookings NOTIFY changed)
    Q_PROPERTY(QVariantList vehicles READ vehicles NOTIFY changed)
    Q_PROPERTY(QVariantMap report READ report NOTIFY changed)
    Q_PROPERTY(int page READ page NOTIFY changed)
    Q_PROPERTY(int pageCount READ pageCount NOTIFY changed)
    Q_PROPERTY(int total READ total NOTIFY changed)
    Q_PROPERTY(QString civilDate READ civilDate NOTIFY changed)
    Q_PROPERTY(QVariantList accounts READ accounts NOTIFY changed)
    Q_PROPERTY(QVariantList accountSessions READ accountSessions NOTIFY changed)
    Q_PROPERTY(bool moreAccounts READ moreAccounts NOTIFY changed)
    Q_PROPERTY(QVariantMap accountSettings READ accountSettings NOTIFY changed)

public:
    explicit ConnectedClient(QObject *parent = nullptr);
    static QUrl verifiedOrigin(const QString &text);

    bool signedIn() const { return !token_.isEmpty() && !role_.isEmpty(); }
    bool busy() const { return busy_; }
    QString displayName() const { return displayName_; }
    QString role() const { return role_; }
    QString message() const { return message_; }
    bool failed() const { return failed_; }
    QVariantList bookings() const { return bookings_; }
    QVariantList vehicles() const { return vehicles_; }
    QVariantMap report() const { return report_; }
    int page() const { return page_; }
    int pageCount() const { return pageCount_; }
    int total() const { return total_; }
    QString civilDate() const;
    QVariantList accounts() const { return accounts_; }
    QVariantList accountSessions() const { return accountSessions_; }
    bool moreAccounts() const { return moreAccounts_; }
    QVariantMap accountSettings() const { return accountSettings_; }

    Q_INVOKABLE void signIn(const QString &origin, const QString &email, const QString &credential, bool usePassword = false);
    Q_INVOKABLE void signOut();
    Q_INVOKABLE void loadBookings(const QString &search, const QString &status, int page = 1);
    Q_INVOKABLE void queryBookings(const QVariantMap &filters, int page);
    Q_INVOKABLE void loadReport(int days, const QString &vehicle = {});
    Q_INVOKABLE void loadFleet(int days = 30);
    Q_INVOKABLE void saveVehicle(const QString &id, int dailyRateCents, bool listed);
    Q_INVOKABLE void changeBooking(const QString &id, const QString &action);
    Q_INVOKABLE QUrl referencePhoto(const QString &name) const;
    Q_INVOKABLE void loadAccounts(const QString &search, int page);
    Q_INVOKABLE void createAccount(const QString &name, const QString &email, const QString &role);
    Q_INVOKABLE void changeAccount(const QString &id, const QString &name, const QString &role, bool enabled);
    Q_INVOKABLE void deleteAccount(const QString &id);
    Q_INVOKABLE void resetAccountKey(const QString &id, const QString &email);
    Q_INVOKABLE void loadAccountSessions(const QString &id);
    Q_INVOKABLE void endAccountSessions(const QString &id, const QString &sessionId);
    Q_INVOKABLE void copyAccessKey(const QString &accessKey) const;
    Q_INVOKABLE QString recoveryLink(const QString &code) const;
    Q_INVOKABLE void copyRecoveryLink(const QString &code) const;
    Q_INVOKABLE void loadAccountSettings();
    Q_INVOKABLE void refreshIdentity();
    Q_INVOKABLE void saveDisplayName(const QString &name);
    Q_INVOKABLE void saveAccountSettings(const QString &email, const QString &current, const QString &password);

signals:
    void changed();
    void accessKeyIssued(const QString &email, const QString &accessKey, bool needsSignIn, bool recovery);

private:
    using Response = std::function<void(int, const QJsonObject &)>;
    void request(QUrl endpoint, const QByteArray &method, const QJsonObject &body, bool authorised, Response complete,
                 bool background = false);
    QUrl url(const QString &path) const;
    void finish(const QString &message = {}, bool failed = false);
    void clearSession();
    bool accept(int status, const QJsonObject &body);
    void fetchBookings(const QString &success = {});
    void fetchFleet(const QString &success = {});
    void fetchReport(int days, bool thenFleet = false, const QString &success = {}, const QString &vehicle = {});
    void fetchAccounts(const QString &success = {});
    void fetchAccountSessions(const QString &id, const QString &success = {});
    QString accountSessionsPath(const QString &id) const;

    QNetworkAccessManager network_;
    QTimer expiry_;
    QUrl origin_;
    QByteArray token_;
    QString displayName_;
    QString role_;
    QString message_;
    QUrlQuery bookingQuery_;
    QVariantList bookings_;
    QVariantList vehicles_;
    QVariantMap report_;
    QUrlQuery accountsQuery_;
    QVariantList accounts_;
    QVariantList accountSessions_;
    QVariantMap accountSettings_;
    bool moreAccounts_ = false;
    int page_ = 1;
    int pageCount_ = 1;
    int total_ = 0;
    int reportPeriod_ = 30;
    bool busy_ = false;
    bool failed_ = false;
    bool identityPending_ = false;
    int identityRevision_ = 0;
};
