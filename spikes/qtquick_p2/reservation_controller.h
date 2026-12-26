#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <functional>
#include <utility>
#include "src/application/e2/application_repository.h"

// GUI-thread only; QML receives exact formatted amounts and string IDs.
class ReservationController final : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool supported READ supported CONSTANT)
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(QVariantList profiles READ profiles NOTIFY changed)
    Q_PROPERTY(QVariantList rows READ rows NOTIFY changed)
    Q_PROPERTY(QString todayText READ todayText NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString quoteText READ quoteText NOTIFY changed)
    Q_PROPERTY(bool canConfirm READ canConfirm NOTIFY changed)
public:
    explicit ReservationController(ApplicationRepository *repo,std::function<void()> committed,QObject *parent=nullptr)
        :QObject(parent),m_repo(repo),m_supported(repo&&repo->supportsReservations()),m_committed(std::move(committed)){}
    bool supported()const{return m_supported;}
    bool available()const{return m_available;}
    QVariantList profiles()const{return m_profiles;}
    QVariantList rows()const{return m_rows;}
    QString todayText()const{return m_repo?m_repo->today().toString(Qt::ISODate):QString();}
    QString message()const{return m_message;}
    QString quoteText()const{return m_review?QString("%1 | %2 to %3 | R %4")
        .arg(m_review->vehicleName,m_review->start.toString(Qt::ISODate),m_review->end.toString(Qt::ISODate),formatBookingCents(m_review->totalCents)):QString();}
    bool canConfirm()const{return m_available&&m_review.has_value();}
    Q_INVOKABLE void refresh(){
        m_review.reset();m_profiles.clear();m_rows.clear();m_available=false;
        if(m_supported){
            const auto profiles=m_repo->profiles();
            const auto rows=m_repo->reservations();
            if(profiles&&rows){
                const QStringList names={"Ari Mokoena","Leo Maseko","Lerato Nkosi","Thabo Ndlovu",
                    "Amelia Botha","Kabelo Dube","Zanele Khumalo","Daniel Jacobs"};
                const auto customerLabel=[&names](int id){return names.value(id-1,QStringLiteral("Customer profile"));};
                for(const auto &p:*profiles)m_profiles.append(QVariantMap{{"id",p.id},{"name",customerLabel(p.id)}});
                const auto today=m_repo->today();
                for(const auto &r:*rows)m_rows.append(QVariantMap{
                    {"id",QString::number(r.id)},{"profile",customerLabel(r.profileId)},
                    {"vehicle",r.vehicleId},{"start",r.start.toString(Qt::ISODate)},{"end",r.end.toString(Qt::ISODate)},
                    {"total",formatBookingCents(r.totalCents)},{"status",r.status=="RESERVED"&&r.start<today?QString("OVERDUE"):r.status},
                    {"rental",r.rentalId},{"canCancel",r.status=="RESERVED"},
                    {"canConvert",r.status=="RESERVED"&&r.start==today}});
                m_available=true;
            }else m_message="Reservation records unavailable. Refresh to retry.";
        }
        emit changed();
    }
    Q_INVOKABLE void discardReview(){m_review.reset();emit changed();}
    Q_INVOKABLE bool preview(int profile,const QString &vehicle,const QString &from,const QString &to){
        m_review.reset();
        if(!m_available)return report("Refresh the reservation workspace first.");
        const auto start=QDate::fromString(from.trimmed(),Qt::ISODate),end=QDate::fromString(to.trimmed(),Qt::ISODate);
        if(!start.isValid()||!end.isValid()||start.toString(Qt::ISODate)!=from.trimmed()||
           end.toString(Qt::ISODate)!=to.trimmed())return report("Use valid dates in YYYY-MM-DD format.");
        m_review=m_repo->previewReservation(profile,vehicle,start,end);
        return report(m_review?"Review the reserved amount and dates before saving.":"Reservation unavailable. Check profile, dates, vehicle and existing commitments.",m_review.has_value());
    }
    Q_INVOKABLE bool confirm(){
        if(!canConfirm())return report("Review a fresh reservation quote.");
        const auto review=*m_review;m_review.reset();
        const auto result=m_repo->confirmReservation(review);
        return finish(result,QString("Reservation %1 saved.").arg(result.id));
    }
    Q_INVOKABLE bool cancel(const QString &id){
        bool ok=false;const auto n=id.toLongLong(&ok);
        if(!m_available||!ok||n<=0||QString::number(n)!=id)return report("Select a valid reservation.");
        return finish(m_repo->cancelReservation(n),"Reservation cancelled. History retained.");
    }
    Q_INVOKABLE bool convert(const QString &id){return convertWithCondition(id,{});}
    Q_INVOKABLE bool convertInspected(const QString &id,const QString &condition){
        if(condition.isEmpty())return report("Select a checkout condition.");
        return convertWithCondition(id,condition);
    }
private:
    bool convertWithCondition(const QString &id,const QString &condition){
        bool ok=false;const auto n=id.toLongLong(&ok);
        if(!m_available||!ok||n<=0||QString::number(n)!=id)return report("Select a valid reservation.");
        const auto result=condition.isEmpty()?m_repo->convertReservation(n):m_repo->convertInspected(n,condition);
        return finish(result,QString("Rental %1 created from the reserved amount.").arg(result.rentalId));
    }
signals:
    void changed();
private:
    bool report(const QString &text,bool ok=false){m_message=text;emit changed();return ok;}
    bool finish(const ReservationCommandResult &r,const QString &success){
        if(r.ok()){
            if(m_committed)m_committed();
            refresh();return report(m_available?success:success+" Refresh records to retry reading.",true);
        }
        refresh();
        return report(r.status==FleetLifecycleResult::Stale?"Quote changed. Review again.":
            r.status==FleetLifecycleResult::Unavailable?"Reservation or vehicle is no longer eligible. Refresh and review.":
            "No change confirmed. Check the inputs and retry.");
    }
    ApplicationRepository *m_repo=nullptr;
    bool m_supported=false,m_available=false;
    std::function<void()> m_committed;
    QVariantList m_profiles,m_rows;
    QString m_message;
    std::optional<ReservationReview> m_review;
};
