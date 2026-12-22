#ifndef RENTAL_STUDIO_FLEET_PRESENTATION_H
#define RENTAL_STUDIO_FLEET_PRESENTATION_H

#include <QAbstractListModel>
#include <QSortFilterProxyModel>
#include <QVariantList>
#include <QVariantMap>
#include <QRegularExpression>
#include <functional>
#include <utility>
#include "src/application/fleet_read_service.h"
#include "src/application/e2/application_repository.h"

// The P3 typed application read boundary snapshots RentalSystem objects as
// values from disposable fictional fixtures. No Vehicle* reaches QML.
class FleetModel final : public QAbstractListModel {
    Q_OBJECT
public:
    enum Role {
        VehicleId = Qt::UserRole + 1,
        DisplayName, VehicleType, DailyRate, Available, Details, DailyRateText, DailyCents, Retired, Maintenance
    };
    explicit FleetModel(const FleetReadService &readService, QObject *parent = nullptr)
        : QAbstractListModel(parent), m_readService(readService),
          m_vehicles() { refresh(); }
    // Explicitly re-snapshot the authoritative domain only when the caller
    // knows its transaction has committed. No implicit polling or UI writes.
    void refresh() {
        auto snapshot=m_readService.snapshot();
        // Reuse the existing model indexes when the authoritative snapshot
        // keeps the same identities in the same order. A booking, return or
        // maintenance operation normally changes only one row. Preserve reset
        // behavior for additions, removals, reorder and unavailable snapshots.
        bool sameRows=m_available&&snapshot.has_value()&&snapshot->size()==m_vehicles.size();
        if(sameRows)for(qsizetype i=0;i<m_vehicles.size();++i){
            if(m_vehicles.at(i).id!=snapshot->at(i).id){sameRows=false;break;}
        }
        if(!sameRows){
            beginResetModel();
            m_available=snapshot.has_value();
            m_vehicles=snapshot.value_or(QList<FleetVehicleSummary>{});
            endResetModel();
            return;
        }
        QList<int> changed;
        for(qsizetype i=0;i<m_vehicles.size();++i){
            const auto &a=m_vehicles.at(i),&b=snapshot->at(i);
            if(a.brand!=b.brand||a.model!=b.model||a.type!=b.type||a.details!=b.details||
               a.legacyDailyRate!=b.legacyDailyRate||a.available!=b.available||
               a.dailyCents!=b.dailyCents||a.retired!=b.retired||
               a.specification!=b.specification||a.maintenance!=b.maintenance)
                changed.append(int(i));
        }
        // Publish the complete coherent snapshot before notifying the proxy;
        // its dynamic filtering and sorting can then read every updated row.
        m_vehicles=std::move(*snapshot);
        for(const int row:changed)emit dataChanged(index(row,0),index(row,0));
    }
    bool snapshotAvailable() const {return m_available;}
    const FleetVehicleSummary *findById(const QString &id) const {
        for (const auto &item : m_vehicles) {
            if (item.id.compare(id.trimmed(), Qt::CaseInsensitive) == 0)
                return &item;
        }
        return nullptr;
    }
    QVariantList availableHighlights(int limit = 2) const {
        QVariantList rows;
        for (const auto &vehicle : m_vehicles) {
            if (!vehicle.available)
                continue;
            rows.append(QVariantMap{
                {QStringLiteral("vehicleId"), vehicle.id},
                {QStringLiteral("displayName"), vehicle.displayName()},
                {QStringLiteral("vehicleType"), vehicle.type},
                {QStringLiteral("dailyRate"), vehicle.legacyDailyRate},
                {QStringLiteral("dailyRateText"),vehicle.dailyCents>0?formatBookingCents(vehicle.dailyCents):QString::number(vehicle.legacyDailyRate,'f',2)}
            });
            if (rows.size() >= limit)
                break;
        }
        return rows;
    }
    int retiredCount() const {
        int count=0; for(const auto &v:m_vehicles)count+=v.retired;return count;
    }
    int maintenanceCount() const {int count=0;for(const auto &v:m_vehicles)count+=v.maintenance;return count;}
    int availableCount() const {
        int count = 0;
        for (const auto &v : m_vehicles) count += v.available;
        return count;
    }
    // Count the whole committed domain snapshot, never the search/status proxy.
    int countType(const QString &type) const {
        int count = 0;
        for (const auto &v : m_vehicles)
            count += v.type.compare(type, Qt::CaseInsensitive) == 0;
        return count;
    }
    int rowCount(const QModelIndex &parent = QModelIndex()) const override {
        return parent.isValid() ? 0 : m_vehicles.size();
    }
    QVariant data(const QModelIndex &index, int role) const override {
        if (!index.isValid() || index.row() < 0 || index.row() >= m_vehicles.size())
            return {};
        const FleetVehicleSummary &v = m_vehicles.at(index.row());
        switch (role) {
        case VehicleId: return v.id;
        case DisplayName: return v.displayName();
        case VehicleType: return v.type;
        case DailyRate: return v.legacyDailyRate;
        case DailyRateText: return v.dailyCents>0?formatBookingCents(v.dailyCents):QString::number(v.legacyDailyRate,'f',2);
        case DailyCents: return v.dailyCents;
        case Available: return v.available;
        case Retired: return v.retired;
        case Maintenance: return v.maintenance;
        case Details: return v.details;
        default: return {};
        }
    }
    QHash<int, QByteArray> roleNames() const override {
        return {{VehicleId,"vehicleId"},{DisplayName,"displayName"},
                {VehicleType,"vehicleType"},{DailyRate,"dailyRate"},
                {Available,"available"},{Details,"details"},{DailyRateText,"dailyRateText"},{DailyCents,"dailyCents"},{Retired,"retired"},{Maintenance,"maintenance"}};
    }
private:
    const FleetReadService &m_readService;
    QList<FleetVehicleSummary> m_vehicles;
    bool m_available=false;
};

class FleetProxy final : public QSortFilterProxyModel {
    Q_OBJECT
public:
    explicit FleetProxy(QObject *parent = nullptr) : QSortFilterProxyModel(parent) {
        setDynamicSortFilter(true);
        sort(0);
    }
    void setQuery(const QString &query) {
        if (m_query == query) return;
        m_query = query;
        invalidateFilter();
    }
    void setStatus(const QString &status) {
        if (m_status == status) return;
        m_status = status;
        invalidateFilter();
    }
    void setSortBy(const QString &sortBy) {
        if (m_sortBy == sortBy) return;
        m_sortBy = sortBy;
        invalidate();
        sort(0);
    }
protected:
    bool filterAcceptsRow(int row, const QModelIndex &parent) const override {
        const auto idx = sourceModel()->index(row, 0, parent);
        const QString id = idx.data(FleetModel::VehicleId).toString();
        const QString name = idx.data(FleetModel::DisplayName).toString();
        const bool available = idx.data(FleetModel::Available).toBool();
        const bool retired=idx.data(FleetModel::Retired).toBool();
        const bool maintenance=idx.data(FleetModel::Maintenance).toBool();
        const bool queryMatch = id.contains(m_query, Qt::CaseInsensitive) ||
                                name.contains(m_query, Qt::CaseInsensitive);
        const bool statusMatch = m_status == "All" ||
                                 (m_status == "Available" && available) ||
                                 (m_status == "Rented" && !available && !retired && !maintenance) ||
                                 (m_status == "Maintenance" && maintenance) ||
                                 (m_status == "Retired" && retired);
        return queryMatch && statusMatch;
    }
    bool lessThan(const QModelIndex &lhs, const QModelIndex &rhs) const override {
        if (m_sortBy == "Rate") {
            const qint64 ac=lhs.data(FleetModel::DailyCents).toLongLong(),bc=rhs.data(FleetModel::DailyCents).toLongLong();
            if(ac>0&&bc>0&&ac!=bc)return ac<bc;
            const double a = lhs.data(FleetModel::DailyRate).toDouble();
            const double b = rhs.data(FleetModel::DailyRate).toDouble();
            if (a != b) return a < b;
        }
        return QString::localeAwareCompare(
                   lhs.data(FleetModel::DisplayName).toString(),
                   rhs.data(FleetModel::DisplayName).toString()) < 0;
    }
private:
    QString m_query;
    QString m_status = "All";
    QString m_sortBy = "Name";
};

class FleetController final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QObject* visibleModel READ visibleModel CONSTANT)
    Q_PROPERTY(QString query READ query WRITE setQuery NOTIFY queryChanged)
    Q_PROPERTY(QString status READ status WRITE setStatus NOTIFY statusChanged)
    Q_PROPERTY(QString sortBy READ sortBy WRITE setSortBy NOTIFY sortByChanged)
    Q_PROPERTY(QString selectedId READ selectedId NOTIFY selectionChanged)
    Q_PROPERTY(QString selectedName READ selectedName NOTIFY selectionChanged)
    Q_PROPERTY(QString selectedType READ selectedType NOTIFY selectionChanged)
    Q_PROPERTY(QString selectedDetails READ selectedDetails NOTIFY selectionChanged)
    Q_PROPERTY(QString selectedRate READ selectedRate NOTIFY selectionChanged)
    Q_PROPERTY(bool selectedAvailable READ selectedAvailable NOTIFY selectionChanged)
    Q_PROPERTY(bool selectedRetired READ selectedRetired NOTIFY selectionChanged)
    Q_PROPERTY(int retiredCount READ retiredCount NOTIFY fleetChanged)
    Q_PROPERTY(bool selectedMaintenance READ selectedMaintenance NOTIFY selectionChanged)
    Q_PROPERTY(int maintenanceCount READ maintenanceCount NOTIFY fleetChanged)
    Q_PROPERTY(QString editMessage READ editMessage NOTIFY editMessageChanged)
    Q_PROPERTY(bool snapshotAvailable READ snapshotAvailable NOTIFY fleetChanged)
    Q_PROPERTY(int totalCount READ totalCount NOTIFY fleetChanged)
    Q_PROPERTY(int availableCount READ availableCount NOTIFY fleetChanged)
    Q_PROPERTY(QVariantList availableHighlights READ availableHighlights NOTIFY fleetChanged)
    // Complete, unfiltered fictional fleet names for read-only cross-workspace labels.
    Q_PROPERTY(QVariantMap vehicleNames READ vehicleNames NOTIFY fleetChanged)
    Q_PROPERTY(int carCount READ carCount NOTIFY fleetChanged)
    Q_PROPERTY(int motorcycleCount READ motorcycleCount NOTIFY fleetChanged)
    Q_PROPERTY(int rentedCount READ rentedCount NOTIFY fleetChanged)
public:
    explicit FleetController(RentalSystem &system, QObject *parent = nullptr)
        : QObject(parent), m_readService(system), m_source(m_readService, this), m_proxy(this) {
        m_proxy.setSourceModel(&m_source);
        m_proxy.sort(0);
    }
    explicit FleetController(ApplicationRepository &repository,QObject *parent=nullptr)
        : QObject(parent),m_readService(repository),m_source(m_readService,this),m_proxy(this),m_repository(&repository) {
        m_proxy.setSourceModel(&m_source); m_proxy.sort(0);
    }
    bool snapshotAvailable() const {return m_source.snapshotAvailable();}
    QObject *visibleModel() { return &m_proxy; }
    QString query() const { return m_query; }
    QString status() const { return m_status; }
    QString sortBy() const { return m_sort; }
    void setQuery(const QString &query) {
        if (query == m_query) return;
        m_query = query;
        m_proxy.setQuery(query);
        clearHiddenSelection();
        emit queryChanged();
    }
    void setStatus(const QString &status) {
        if (status != "All" && status != "Available" && status != "Rented" &&
            !(m_repository && status=="Retired") &&
            !(m_repository && m_repository->supportsOperations() && status=="Maintenance")) return;
        if (status == m_status) return;
        m_status = status;
        m_proxy.setStatus(status);
        clearHiddenSelection();
        emit statusChanged();
    }
    void setSortBy(const QString &sort) {
        if (sort != "Name" && sort != "Rate") return;
        if (sort == m_sort) return;
        m_sort = sort;
        m_proxy.setSortBy(sort);
        emit sortByChanged();
    }
    QString selectedId() const { return m_selectedId; }
    QString selectedName() const {
        const auto *v = selectedVehicle();
        return v ? v->displayName() : QString();
    }
    QString selectedType() const {
        const auto *v = selectedVehicle();
        return v ? v->type : QString();
    }
    QString selectedDetails() const {
        const auto *v = selectedVehicle();
        return v ? v->details : QString();
    }
    QString selectedRate() const {
        const auto *v = selectedVehicle();
        return v ? (v->dailyCents>0?formatBookingCents(v->dailyCents):QString::number(v->legacyDailyRate,'f',2)) : QString();
    }
    bool selectedAvailable() const {
        const auto *v = selectedVehicle();
        return v && v->available;
    }
    int totalCount() const { return m_source.rowCount(); }
    int availableCount() const { return m_source.availableCount(); }
    QVariantList availableHighlights() const { return m_source.availableHighlights(); }
    QVariantMap vehicleNames() const {
        QVariantMap names;
        for (int row = 0; row < m_source.rowCount(); ++row) {
            const auto index = m_source.index(row, 0);
            const QString id = m_source.data(index, FleetModel::VehicleId).toString();
            if (const auto *vehicle = m_source.findById(id))
                names.insert(id, vehicle->displayName());
        }
        return names;
    }
    int carCount() const { return m_source.countType(QStringLiteral("Car")); }
    int motorcycleCount() const { return m_source.countType(QStringLiteral("Motorcycle")); }
    bool selectedRetired() const {const auto *v=selectedVehicle();return v&&v->retired;}
    int retiredCount() const {return m_source.retiredCount();}
    bool selectedMaintenance()const{const auto *v=selectedVehicle();return v&&v->maintenance;}
    int maintenanceCount()const{return m_source.maintenanceCount();}
    int rentedCount() const { return totalCount() - availableCount() - retiredCount() - maintenanceCount(); }
    QString editMessage() const {return m_editMessage;}
    void setCustomPhotoGuard(std::function<bool(const QString&)> guard) {m_customPhoto=std::move(guard);}
    Q_INVOKABLE QVariantMap beginEdit(const QString &id) {
        m_review.reset();setEditMessage({});
        if(!m_repository)return {};
        auto v=m_readService.vehicleById(id);
        if(!v||(!v->available&&!v->retired)) {setEditMessage("Vehicle is unavailable for editing.");return {};}
        m_review=v;
        return {{"id",v->id},{"brand",v->brand},{"model",v->model},{"kind",v->type},
                {"spec",v->specification},{"rate",formatBookingCents(v->dailyCents)},{"retired",v->retired}};
    }
    Q_INVOKABLE bool saveEdit(const QString &brand,const QString &model,const QString &rate,int spec) {
        if(!m_repository||!m_review||!snapshotAvailable())return setEditMessage("Refresh and review the vehicle again.");
        const auto text=rate.trimmed();
        static const QRegularExpression decimal(QStringLiteral("^[0-9]{1,7}(?:[.][0-9]{1,2})?$"));
        if(!decimal.match(text).hasMatch())return setEditMessage("Enter a positive rate with no more than two decimal places.");
        const auto parts=text.split(QLatin1Char('.'));
        const qint64 cents=parts.value(0).toLongLong()*100+
            (parts.size()==2?parts[1].leftJustified(2,QLatin1Char('0')).toInt():0);
        const auto &v=*m_review;
        if((v.brand.trimmed().compare(brand.trimmed(),Qt::CaseInsensitive)!=0||
            v.model.trimmed().compare(model.trimmed(),Qt::CaseInsensitive)!=0)&&
            m_customPhoto&&m_customPhoto(v.id))
            return setEditMessage("Restore the original image or remove the custom photo before changing make or model.");
        const auto result=m_repository->editVehicle({v,brand,model,spec,cents});
        return finishLifecycle(result,"Vehicle changes saved.");
    }
    Q_INVOKABLE bool applyRetirement(bool retired) {
        if(!m_repository||!m_review||!snapshotAvailable()||retired==m_review->retired)
            return setEditMessage("Review the current vehicle status again.");
        const auto fresh=m_readService.vehicleById(m_review->id);
        if(!fresh||fresh->retired!=m_review->retired||(!fresh->available&&!fresh->retired))
            return setEditMessage("Vehicle status changed. Review again.");
        return finishLifecycle(m_repository->setRetired(m_review->id,retired),
                               retired?"Vehicle retired. History retained.":"Vehicle returned to service.");
    }
    Q_INVOKABLE void cancelEdit() {m_review.reset();}


    // An application command, NOT a QML Button, should call this after a
    // successful domain commit. Refresh both Fleet and Rentals in the same
    // non-reentrant caller turn so Overview/Fleet cannot stay stale.
    Q_INVOKABLE void retrySnapshot() { refreshAfterCommit(); }
    void refreshAfterCommit() {
        const QString previouslySelected = m_selectedId;
        m_source.refresh();
        if (!m_selectedId.isEmpty() && selectedVisibleIndex() < 0)
            m_selectedId.clear();
        emit fleetChanged();
        // Existing QML selected-rate/status roles depend on this signal even
        // when the same selected ID now has different domain properties.
        if (!previouslySelected.isEmpty())
            emit selectionChanged();
    }

    Q_INVOKABLE void selectById(const QString &id) {
        const auto *vehicle = m_source.findById(id);
        if (!vehicle) return;
        if (m_selectedId == vehicle->id) return;
        m_selectedId = vehicle->id;
        emit selectionChanged();
    }
    // Visible rows are defined by the authoritative C++ proxy, not QML's
    // scroll offsets. Keyboard navigation therefore follows filtered/sorted IDs.
    Q_INVOKABLE int selectedVisibleIndex() const {
        if (m_selectedId.isEmpty()) return -1;
        for (int row = 0; row < m_proxy.rowCount(); ++row) {
            if (m_proxy.index(row, 0).data(FleetModel::VehicleId).toString()
                == m_selectedId) return row;
        }
        return -1;
    }
    Q_INVOKABLE void selectVisibleIndex(int row) {
        if (row < 0 || row >= m_proxy.rowCount()) return;
        selectById(m_proxy.index(row, 0).data(FleetModel::VehicleId).toString());
    }
    Q_INVOKABLE void clearSelection() {
        if (m_selectedId.isEmpty()) return;
        m_selectedId.clear();
        emit selectionChanged();
    }
signals:
    void queryChanged();
    void statusChanged();
    void sortByChanged();
    void selectionChanged();
    void fleetChanged();
    void editMessageChanged();
private:
    bool setEditMessage(const QString &message) {m_editMessage=message;emit editMessageChanged();return false;}
    bool finishLifecycle(FleetLifecycleResult result,const QString &success) {
        switch(result) {
        case FleetLifecycleResult::Saved: {
            m_review.reset();refreshAfterCommit();setEditMessage(success);return true;
        }
        case FleetLifecycleResult::Invalid:return setEditMessage("Check the make, model, rate and specifications.");
        case FleetLifecycleResult::Unavailable:return setEditMessage("Vehicle has an active rental or its state has changed.");
        case FleetLifecycleResult::Stale:return setEditMessage("Vehicle changed since review. Close and reopen the editor.");
        default:return setEditMessage("Vehicle not saved. No change confirmed.");
        }
    }
    // Clearing a now-invisible ID prevents the Inspector from describing a
    // vehicle that no longer exists in the user's filtered Fleet view.
    void clearHiddenSelection() {
        if (!m_selectedId.isEmpty() && selectedVisibleIndex() < 0)
            clearSelection();
    }
    const FleetVehicleSummary *selectedVehicle() const {
        return m_selectedId.isEmpty()
            ? nullptr : m_source.findById(m_selectedId);
    }
    FleetReadService m_readService;
    FleetModel m_source;
    FleetProxy m_proxy;
    QString m_query;
    QString m_status = "All";
    QString m_sort = "Name";
    QString m_selectedId;
    ApplicationRepository *m_repository=nullptr;
    std::optional<FleetVehicleSummary> m_review;
    std::function<bool(const QString&)> m_customPhoto;
    QString m_editMessage;
};

#endif
