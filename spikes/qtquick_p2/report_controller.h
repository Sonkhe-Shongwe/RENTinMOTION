#pragma once
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QUrl>
#include "src/application/e2/operations_report.h"
#include "src/application/rental_quote_service.h"

class ReportController final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool supported READ supported CONSTANT)
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(bool preferencesAvailable READ preferencesAvailable NOTIFY changed)
    Q_PROPERTY(QString kind READ kind NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(QString fleetView READ fleetView NOTIFY changed)
    Q_PROPERTY(QString summary READ summary NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QVariantList rows READ rows NOTIFY changed)
public:
    ReportController(p7fiction::Repository *repo,const QString &parent):m_repo(repo),m_store(parent),
        m_supported(repo&&repo->ready()&&repo->schemaVersion()==3) {
        if(m_supported)m_prefs=m_store.load();
    }
    bool supported()const{return m_supported;}
    bool available()const{return m_report.has_value();}
    bool preferencesAvailable()const{return m_prefs.has_value();}
    QString kind()const{return m_prefs.value_or(e2::WorkspacePreferences{}).reportKind;}
    QString status()const{return m_prefs.value_or(e2::WorkspacePreferences{}).reportStatus;}
    QString fleetView()const{return m_prefs.value_or(e2::WorkspacePreferences{}).fleetView;}
    QString message()const{return m_message;}
    QString summary()const{
        if(!m_report)return "No reviewed report.";
        const auto &r=*m_report;
        const auto count=QString("%1 matching records").arg(r.rows.size());
        if(r.filter.kind=="RENTALS")return count+QString(" | Active %1, returned %2, archived %3 | Booked commitment R %4").arg(r.active).arg(r.returned).arg(r.archived).arg(formatBookingCents(r.bookedCents));
        if(r.filter.kind=="RESERVATIONS")return count+QString(" | Reserved %1, cancelled %2, converted %3 | Outstanding commitment R %4").arg(r.reserved).arg(r.cancelled).arg(r.converted).arg(formatBookingCents(r.reservedCents));
        return count+QString(" | Scheduled %1, cancelled %2, completed %3").arg(r.scheduled).arg(r.cancelled).arg(r.completed);
    }
    QVariantList rows()const{
        QVariantList out;
        if(m_report)for(const auto &r:m_report->rows){
            const auto amount=m_report->filter.kind=="MAINTENANCE"?QString():QString(" | R %1").arg(formatBookingCents(r.commitmentCents));
            const auto extra=r.relatedId.isEmpty()?r.detail:QString("Rental %1").arg(r.relatedId);
            out.append(QVariantMap{{"label",r.id+" | "+r.vehicleId+" | "+r.status+amount},
                {"dates",r.start.toString(Qt::ISODate)+" to "+r.end.toString(Qt::ISODate)},
                {"detail",extra},{"actual",r.actual.toString(Qt::ISODate)}});
        }
        return out;
    }
    Q_INVOKABLE QStringList statuses(const QString &kind)const{return e2::ReportService::statuses(kind);}
    Q_INVOKABLE void invalidate(){m_report.reset();m_message.clear();emit changed();}
    Q_INVOKABLE bool refresh(const QString &kind,const QString &status,const QString &from,const QString &to){
        m_report.reset();
        if(!m_supported)return notify("Reports unavailable in this workspace.");
        const auto a=parse(from),b=parse(to);
        if((!from.trimmed().isEmpty()&&!a.isValid())||(!to.trimmed().isEmpty()&&!b.isValid()))return notify("Use valid YYYY-MM-DD dates or leave blank.");
        m_report=e2::ReportService(*m_repo).read({kind,status,a,b});
        return notify(m_report?"Report updated.":"Report unavailable. Check filters and retry.",available());
    }
    Q_INVOKABLE bool exportReviewed(const QUrl &destination){
        if(!m_report||!destination.isLocalFile())return notify("Review a report and choose a new local CSV file.");
        return e2::ReportService::exportNew(*m_report,destination.toLocalFile())?notify("CSV saved. Source records unchanged.",true):notify("CSV not saved. Choose a new .csv file; existing files are never replaced.");
    }
    Q_INVOKABLE bool savePreferences(const QString &kind,const QString &status,const QString &view){
        const e2::WorkspacePreferences p{kind,status,view};
        if(!m_supported||!m_store.save(p))return notify("Preferences not saved.");
        m_prefs=p;return notify("Workspace preferences saved.",true);
    }
signals:
    void changed();
private:
    static QDate parse(const QString &text){
        const auto value=text.trimmed();const auto date=QDate::fromString(value,Qt::ISODate);
        return date.isValid()&&date.toString(Qt::ISODate)==value?date:QDate{};
    }
    bool notify(const QString &message,bool ok=false){m_message=message;emit changed();return ok;}
    p7fiction::Repository *m_repo;
    e2::PreferencesStore m_store;
    bool m_supported=false;
    std::optional<e2::WorkspacePreferences> m_prefs;
    std::optional<e2::OperationsReport> m_report;
    QString m_message;
};
