#include "src/application/rental_list_model.h"

#include <QVariant>
#include <QVariantMap>
#include <QHash>
#include <QSet>
#include <QLocale>
#include <algorithm>
#include <cmath>
#include <utility>
#include <limits>
#include "src/application/e2/application_repository.h"

namespace {
QString statusText(RentalRecordStatus status) {
    switch (status) {
    case RentalRecordStatus::Active:   return QStringLiteral("Active");
    case RentalRecordStatus::Returned: return QStringLiteral("Returned");
    case RentalRecordStatus::Archived: return QStringLiteral("Archived");
    }
    return QStringLiteral("Unknown");
}

QString dueStateText(RentalDueState due) {
    switch (due) {
    case RentalDueState::NotApplicable: return QStringLiteral("NotApplicable");
    case RentalDueState::NotDue:        return QStringLiteral("NotDue");
    case RentalDueState::DueToday:      return QStringLiteral("DueToday");
    case RentalDueState::Overdue:       return QStringLiteral("Overdue");
    case RentalDueState::Unknown:       return QStringLiteral("Unknown");
    }
    return QStringLiteral("Unknown");
}

struct LocalTotals {
    qint64 booked = 0;
    qint64 completed = 0;
    int starts = 0;
    int occupiedDays = 0;

    void add(qint64 cents, bool finished) {
        booked += cents;
        completed += finished ? cents : 0;
        ++starts;
    }

    QVariantMap values() const {
        return {{"bookedValueCents", booked}, {"returnedValueCents", completed},
                {"starts", starts}, {"bookingCount", starts}, {"occupiedDays", occupiedDays}};
    }
};

QString lengthKey(qint64 days) {
    if (days < 1) return {};
    if (days <= 2) return QStringLiteral("short");
    return days <= 6 ? QStringLiteral("standard") : QStringLiteral("extended");
}

QDate rentalUseEnd(const RentalRecordSummary &rental, const QDate &today) {
    if (!rental.startDate.isValid()) return {};
    if (rental.status == RentalRecordStatus::Active) return today.addDays(1);
    if (!rental.actualReturnDate.isValid() || rental.actualReturnDate < rental.startDate) return {};
    return std::max(rental.startDate.addDays(1), rental.actualReturnDate);
}

double utilisation(int days, int capacity) {
    return capacity > 0 ? qRound(1000.0 * days / capacity) / 10.0 : 0.0;
}
}

QVariantMap RentalListModel::localInsights(int period, const QVariantMap &vehicleNames, int availableVehicles, const QString &vehicleId) const {
    if (!m_snapshotAvailable || (period != 7 && period != 30 && period != 90)
        || (!vehicleId.isEmpty() && !vehicleNames.contains(vehicleId))) return {};
    const auto today = QDate::currentDate();
    const auto start = today.addDays(1 - period);
    const auto previousStart = start.addDays(-period);
    const int step = period == 7 ? 1 : 7;
    QList<LocalTotals> intervals((period + step - 1) / step);
    QList<LocalTotals> previousIntervals(intervals.size());
    QHash<QString, LocalTotals> byVehicle;
    QHash<QString, QSet<QDate>> occupancy;
    QList<RentalRecordSummary> overdue;
    QList<RentalRecordSummary> dueToday;
    LocalTotals total;
    LocalTotals previous;
    QHash<QString, int> lengthCounts;
    qint64 scheduledDays = 0;
    int timedContracts = 0;
    constexpr qint64 maxExactCents = 9'007'199'254'740'991; // Keep totals exact in QML as well as C++.
    for (const auto &rental : m_allItems) {
        if (rental.status == RentalRecordStatus::Active && rental.dueState == RentalDueState::Overdue)
            overdue.append(rental);
        if (rental.status == RentalRecordStatus::Active && rental.dueState == RentalDueState::DueToday)
            dueToday.append(rental);
        const auto useEnd = rentalUseEnd(rental, today);
        if (useEnd.isValid() && useEnd > previousStart && vehicleNames.contains(rental.vehicleId)) {
            const auto finalDay = std::min(useEnd, today.addDays(1));
            auto &days = occupancy[rental.vehicleId];
            for (auto day = std::max(rental.startDate, previousStart); day < finalDay; day = day.addDays(1)) days.insert(day);
        }
        if (!rental.startDate.isValid() || rental.startDate < previousStart || rental.startDate > today) continue;
        const double legacyCents = rental.legacyTotal * 100;
        if (rental.totalCents <= 0 && (!std::isfinite(legacyCents) || legacyCents < 0 || legacyCents > maxExactCents)) return {};
        const qint64 cents = rental.totalCents > 0 ? rental.totalCents : qRound64(legacyCents);
        const bool finished = rental.status != RentalRecordStatus::Active;
        const bool selected = vehicleId.isEmpty() || rental.vehicleId == vehicleId;
        if (rental.startDate < start) {
            if (!selected) continue;
            if (cents > maxExactCents - previous.booked) return {};
            previous.add(cents, finished);
            previousIntervals[previousStart.daysTo(rental.startDate) / step].add(cents, finished);
            continue;
        }
        auto &vehicle = byVehicle[rental.vehicleId];
        if (cents > maxExactCents - vehicle.booked) return {};
        vehicle.add(cents, finished);
        if (!selected) continue;
        if (cents > maxExactCents - total.booked) return {};
        total.add(cents, finished);
        intervals[start.daysTo(rental.startDate) / step].add(cents, finished);
        const auto days = rental.startDate.daysTo(rental.expectedReturnDate);
        const auto key = lengthKey(days);
        if (!key.isEmpty()) {
            ++lengthCounts[key];
            scheduledDays += days;
            ++timedContracts;
        }
    }
    for (auto vehicle = occupancy.cbegin(); vehicle != occupancy.cend(); ++vehicle) {
        const bool selected = vehicleId.isEmpty() || vehicle.key() == vehicleId;
        for (const auto &day : vehicle.value()) {
            if (day >= start) {
                ++byVehicle[vehicle.key()].occupiedDays;
                if (selected) { ++total.occupiedDays; ++intervals[start.daysTo(day) / step].occupiedDays; }
            } else if (selected) {
                ++previous.occupiedDays;
                ++previousIntervals[previousStart.daysTo(day) / step].occupiedDays;
            }
        }
    }
    const int registered = vehicleId.isEmpty() ? static_cast<int>(vehicleNames.size()) : 1;
    const auto bucketsFor = [period, step, registered](const QList<LocalTotals> &groups, const QDate &firstDay) {
        QVariantList buckets;
        for (int i = 0; i < groups.size(); ++i) {
            auto bucket = groups.at(i).values();
            const int end = std::min(period, (i + 1) * step);
            bucket.insert("from", firstDay.addDays(i * step).toString(Qt::ISODate));
            bucket.insert("through", firstDay.addDays(end - 1).toString(Qt::ISODate));
            bucket.insert("dayCount", end - i * step);
            bucket.insert("utilisationPercent", utilisation(groups.at(i).occupiedDays, (end - i * step) * registered));
            buckets.append(bucket);
        }
        return buckets;
    };
    QVariantList vehicles;
    for (auto row = vehicleNames.cbegin(); row != vehicleNames.cend(); ++row) {
        const auto totals = byVehicle.value(row.key());
        auto vehicle = totals.values();
        vehicle.insert("id", row.key());
        vehicle.insert("name", row.value());
        vehicle.insert("utilisationPercent", utilisation(totals.occupiedDays, period));
        vehicles.append(vehicle);
    }
    const auto queue = [&vehicleNames](QList<RentalRecordSummary> &records) -> QVariantMap {
        std::sort(records.begin(), records.end(), [](const auto &a, const auto &b) {
            return a.expectedReturnDate == b.expectedReturnDate ? a.rentalId < b.rentalId : a.expectedReturnDate < b.expectedReturnDate;
        });
        QVariantList rows;
        for (const auto &rental : records.first(std::min<qsizetype>(4, records.size())))
            rows.append(QVariantMap{{"id", rental.rentalId}, {"vehicleName", vehicleNames.value(rental.vehicleId, rental.vehicleId)},
                                   {"returnDue", rental.expectedReturnDate.toString(Qt::ISODate)}});
        return {{"total", records.size()}, {"bookings", rows}};
    };
    auto summary = total.values();
    summary.insert("available", availableVehicles);
    summary.insert("registered", registered);
    summary.insert("utilisationPercent", utilisation(total.occupiedDays, period * registered));
    auto previousSummary = previous.values();
    previousSummary.insert("utilisationPercent", utilisation(previous.occupiedDays, period * registered));
    const QVariantMap comparison{{"start", previousStart.toString(Qt::ISODate)}, {"through", start.addDays(-1).toString(Qt::ISODate)},
        {"hasRecords", previous.starts > 0 || previous.occupiedDays > 0}, {"summary", previousSummary}, {"intervals", bucketsFor(previousIntervals, previousStart)}};
    const QVariantMap lengths{{"short", lengthCounts.value("short")}, {"standard", lengthCounts.value("standard")},
        {"extended", lengthCounts.value("extended")}};
    const QVariantMap contracts{{"averageDays", timedContracts ? QVariant(double(scheduledDays) / timedContracts) : QVariant()},
        {"lengths", lengths}, {"timedContracts", timedContracts}};
    return {{"today", today.toString(Qt::ISODate)}, {"start", start.toString(Qt::ISODate)}, {"period", period}, {"vehicle", vehicleId},
            {"summary", summary}, {"vehicles", vehicles}, {"intervals", bucketsFor(intervals, start)}, {"previous", comparison}, {"contracts", contracts},
            {"queues", QVariantMap{{"overdue", queue(overdue)}, {"dueToday", queue(dueToday)}}}};
}


// P5 overview metrics always use the *entire* authoritative read snapshot.
// A UI filter is a presentation choice, not an operational data boundary.
int RentalListModel::activeCount() const {
    int n=0;
    for(const auto &item:m_allItems)
        if(item.status==RentalRecordStatus::Active) ++n;
    return n;
}
int RentalListModel::historyCount() const {
    int n=0;
    for(const auto &item:m_allItems)
        if(item.status!=RentalRecordStatus::Active) ++n;
    return n;
}
int RentalListModel::overdueCount() const {
    int n=0;
    for(const auto &item:m_allItems)
        if(item.status==RentalRecordStatus::Active &&
           item.dueState==RentalDueState::Overdue) ++n;
    return n;
}
int RentalListModel::dueTodayCount() const {
    int n=0;
    for(const auto &item:m_allItems)
        if(item.status==RentalRecordStatus::Active &&
           item.dueState==RentalDueState::DueToday) ++n;
    return n;
}
QString RentalListModel::amountText(const QString &rentalId,bool daily) const {
    if(!m_snapshotAvailable)return {};
    for(const auto &r:m_allItems)if(r.rentalId==rentalId) {
        const qint64 cents=daily?r.dailyCents:r.totalCents;
        return cents>0?formatBookingCents(cents):QString::number(daily?r.legacyDailyRate:r.legacyTotal,'f',2);
    }
    return {};
}

QString RentalListModel::activeBookedValueText() const {
    if(!m_snapshotAvailable)return QStringLiteral("Unavailable");
    qint64 cents=0;bool legacy=false,exact=false;
    for(const auto &item:m_allItems) {
        if(item.status!=RentalRecordStatus::Active)continue;
        if(item.totalCents<=0){legacy=true;continue;}
        exact=true;
        if(cents>std::numeric_limits<qint64>::max()-item.totalCents)return QStringLiteral("Unavailable");
        cents+=item.totalCents;
    }
    if(legacy&&exact)return QStringLiteral("Unavailable");
    return legacy?QString::number(activeBookedValue(),'f',2):formatBookingCents(cents);
}

double RentalListModel::activeBookedValue() const {
    double amount=0.0;
    for(const auto &item:m_allItems)
        if(item.status==RentalRecordStatus::Active)
            amount+=item.legacyTotal;
    // Contract totals are not actual payments, deposits or realized revenue.
    return amount;
}

QString RentalListModel::oldestOverdueRentalId() const {
    if (!m_snapshotAvailable)
        return {}; // Never route operators using a failed read's cached due state.
    const RentalRecordSummary *oldest=nullptr;
    for(const auto &item:m_allItems) {
        if(item.status!=RentalRecordStatus::Active ||
           item.dueState!=RentalDueState::Overdue)
            continue;
        if(!oldest || item.expectedReturnDate<oldest->expectedReturnDate ||
           (item.expectedReturnDate==oldest->expectedReturnDate &&
            item.rentalId<oldest->rentalId))
            oldest=&item;
    }
    return oldest ? oldest->rentalId : QString{};
}

QVariantMap RentalListModel::oldestOverduePreview() const {
    const QString id = oldestOverdueRentalId();
    if (id.isEmpty())
        return {};
    for (const auto &record : m_allItems) {
        if (record.rentalId == id)
            return {
                {QStringLiteral("rentalId"), record.rentalId},
                {QStringLiteral("vehicleId"), record.vehicleId},
                {QStringLiteral("expectedReturnDate"),
                    record.expectedReturnDate.toString(Qt::ISODate)}
            };
    }
    return {};
}

QVariantList RentalListModel::recentActivities() const {
    if (!m_snapshotAvailable)
        return {}; // Cached records are kept for recovery, not presented as verified.
    // This is latest *contract start date*, not an event/audit log. Do not
    // treat return/archive state changes as a new chronological event.
    QList<RentalRecordSummary> ordered=m_allItems;
    std::sort(ordered.begin(),ordered.end(),
        [](const RentalRecordSummary &a,const RentalRecordSummary &b) {
            if(a.startDate!=b.startDate) return a.startDate>b.startDate;
            return a.rentalId>b.rentalId; // Stable deterministic same-day tie.
        });
    QVariantList rows;
    const int count=std::min(4,static_cast<int>(ordered.size()));
    for(int i=0;i<count;++i) {
        const auto &record=ordered.at(i);
        QVariantMap row;
        row.insert(QStringLiteral("rentalId"),record.rentalId);
        row.insert(QStringLiteral("vehicleId"),record.vehicleId);
        row.insert(QStringLiteral("startDate"),record.startDate.toString(Qt::ISODate));
        row.insert(QStringLiteral("status"),statusText(record.status));
        row.insert(QStringLiteral("total"),record.legacyTotal);
        rows.append(row);
    }
    return rows;
}

QVariantMap RentalListModel::selectedContract() const {
    if (!m_snapshotAvailable || m_selectedRentalId.isEmpty() ||
        rowForId(m_selectedRentalId) < 0)
        return {}; // Never disclose stale or hidden rental selection.
    for (const auto &record : m_allItems) {
        if (record.rentalId != m_selectedRentalId)
            continue;
        // Explicit purpose-limited allowlist; no customer, phone, payments.
        return {
            {QStringLiteral("rentalId"),record.rentalId},
            {QStringLiteral("vehicleId"),record.vehicleId},
            {QStringLiteral("startDate"),record.startDate.toString(Qt::ISODate)},
            {QStringLiteral("expectedReturnDate"),record.expectedReturnDate.toString(Qt::ISODate)},
            {QStringLiteral("actualReturnDate"),record.actualReturnDate.isValid()
                ? record.actualReturnDate.toString(Qt::ISODate) : QString{}},
            {QStringLiteral("days"),record.rentalDays},
            {QStringLiteral("dailyRate"),record.legacyDailyRate},
            {QStringLiteral("total"),record.legacyTotal},
            {QStringLiteral("status"),statusText(record.status)},
            {QStringLiteral("dueState"),dueStateText(record.dueState)}
        };
    }
    return {};
}

RentalListModel::RentalListModel(const RentalReadService &service, QObject *parent)
    : RentalListModel([&service]() -> std::optional<QList<RentalRecordSummary>> {
          return service.snapshot();
      }, parent) {}

RentalListModel::RentalListModel(SnapshotProvider provider, QObject *parent)
    : QAbstractListModel(parent), m_recordsProvider(std::move(provider)) {
    // A failed first read is not interpreted as a successfully loaded
    // business ledger. No production backend uses this constructor yet.
    if(m_recordsProvider) {
        auto records=m_recordsProvider();
        if(records) {
            m_allItems=std::move(*records);
            m_items=m_allItems;
            m_snapshotAvailable=true;
        }
    }
}

int RentalListModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

QVariant RentalListModel::data(const QModelIndex &index, int role) const {
    if (!m_snapshotAvailable)
        return {}; // A retained row is not a verified record after read failure.
    if (!index.isValid() || index.model() != this || index.column() != 0 ||
        index.row() < 0 || index.row() >= m_items.size())
        return {};

    const auto &item = m_items.at(index.row());
    switch (role) {
    case RentalIdRole:           return item.rentalId;
    case VehicleIdRole:          return item.vehicleId;
    case StartDateRole:          return item.startDate;
    case ExpectedReturnDateRole: return item.expectedReturnDate;
    case ActualReturnDateRole:   return item.actualReturnDate;
    case DaysRole:               return item.rentalDays;
    case DailyRateRole:          return item.legacyDailyRate;
    case TotalRole:              return item.legacyTotal;
    case TotalTextRole:          return amountText(item.rentalId);
    case DailyRateTextRole:      return amountText(item.rentalId,true);
    case StatusRole:             return statusText(item.status);
    case DueStateRole:           return dueStateText(item.dueState);
    default:                     return {};
    }
}

QHash<int, QByteArray> RentalListModel::roleNames() const {
    return {
        {RentalIdRole, "rentalId"},
        {VehicleIdRole, "vehicleId"},
        {StartDateRole, "startDate"},
        {ExpectedReturnDateRole, "expectedReturnDate"},
        {ActualReturnDateRole, "actualReturnDate"},
        {DaysRole, "days"},
        {DailyRateRole, "dailyRate"},
        {TotalRole, "total"},
        {StatusRole, "status"},
        {DueStateRole, "dueState"}, {TotalTextRole,"totalText"}, {DailyRateTextRole,"dailyRateText"}
    };
}


QList<RentalRecordSummary> RentalListModel::filtered(
        const QList<RentalRecordSummary> &all) const {
    if (m_statusFilter == QStringLiteral("All") && m_searchText.isEmpty() && !m_insightFrom.isValid() && m_insightVehicle.isEmpty())
        return all;
    QList<RentalRecordSummary> result;
    for (const auto &item : all) {
        const bool active = item.status == RentalRecordStatus::Active;
        const bool matchingStatus =
            m_statusFilter == QStringLiteral("All") ||
            (m_statusFilter == QStringLiteral("Active") && active) ||
            (m_statusFilter == QStringLiteral("Returned") &&
             item.status == RentalRecordStatus::Returned) ||
            (m_statusFilter == QStringLiteral("Archived") &&
             item.status == RentalRecordStatus::Archived) ||
            (m_statusFilter == QStringLiteral("History") && !active) ||
            (m_statusFilter == QStringLiteral("Overdue") && active &&
             item.dueState == RentalDueState::Overdue) ||
            (m_statusFilter == QStringLiteral("DueToday") && active &&
             item.dueState == RentalDueState::DueToday);
        // Search only stable, non-contact identifiers. Never filter using
        // customer name, phone, price, notes or unverified SQL text.
        const bool matchingId = m_searchText.isEmpty() ||
            item.rentalId.contains(m_searchText, Qt::CaseInsensitive) ||
            item.vehicleId.contains(m_searchText, Qt::CaseInsensitive);
        const auto useEnd = m_insightUsage ? rentalUseEnd(item, QDate::currentDate()) : QDate();
        const bool matchingDates = m_insightUsage
            ? useEnd.isValid() && item.startDate <= m_insightThrough && useEnd > m_insightFrom
            : (!m_insightFrom.isValid() || (item.startDate.isValid() && item.startDate >= m_insightFrom)) &&
              (!m_insightThrough.isValid() || (item.startDate.isValid() && item.startDate <= m_insightThrough));
        const bool matchingScope = matchingDates &&
            (m_insightVehicle.isEmpty() || item.vehicleId == m_insightVehicle) &&
            (m_insightLength.isEmpty() || lengthKey(item.startDate.daysTo(item.expectedReturnDate)) == m_insightLength);
        if (matchingStatus && matchingId && matchingScope)
            result.append(item);
    }
    return result;
}

QString RentalListModel::insightScope() const {
    QStringList labels;
    if (m_insightFrom.isValid() && m_insightThrough.isValid()) {
        const QLocale locale(QLocale::English, QLocale::SouthAfrica);
        labels << locale.toString(m_insightFrom, "d MMM yyyy") + QStringLiteral(" – ") + locale.toString(m_insightThrough, "d MMM yyyy");
    }
    if (!m_insightVehicle.isEmpty()) labels << m_insightVehicle;
    if (m_insightUsage) labels << QStringLiteral("Recorded use");
    if (!m_insightLength.isEmpty()) {
        labels << (m_insightLength == "short" ? QStringLiteral("1–2 days") :
                   m_insightLength == "standard" ? QStringLiteral("3–6 days") : QStringLiteral("7+ days"));
    }
    return labels.join(QStringLiteral(" · "));
}

void RentalListModel::setInsightScope(const QString &from, const QString &through, const QString &vehicle, const QString &length, bool usage) {
    const auto start = QDate::fromString(from, Qt::ISODate);
    const auto end = QDate::fromString(through, Qt::ISODate);
    if ((!from.isEmpty() || !through.isEmpty()) && (!start.isValid() || !end.isValid() || start > end)) return;
    if (usage && (!start.isValid() || !end.isValid())) return;
    if (!length.isEmpty() && length != "short" && length != "standard" && length != "extended") return;
    if (m_insightFrom == start && m_insightThrough == end && m_insightVehicle == vehicle && m_insightLength == length && m_insightUsage == usage) return;
    m_insightFrom = start;
    m_insightThrough = end;
    m_insightVehicle = vehicle;
    m_insightLength = length;
    m_insightUsage = usage;
    refilter();
    emit insightScopeChanged();
}

void RentalListModel::setStatusFilter(const QString &filter) {
    // The C++ model, never QML, determines which lifecycle flags are history.
    if (filter != QStringLiteral("All") &&
        filter != QStringLiteral("Active") &&
        filter != QStringLiteral("Returned") &&
        filter != QStringLiteral("Archived") &&
        filter != QStringLiteral("History") &&
        filter != QStringLiteral("Overdue") &&
        filter != QStringLiteral("DueToday"))
        return;
    if (filter == m_statusFilter)
        return;
    m_statusFilter = filter;
    refilter();
    emit statusFilterChanged();
}

void RentalListModel::setSearchText(const QString &text) {
    // A bounded, read-only filter for verified rental and vehicle IDs.
    const QString normalized = text.trimmed().left(80);
    if (normalized == m_searchText)
        return;
    m_searchText = normalized;
    refilter();
    emit searchTextChanged();
}

void RentalListModel::refilter() {
    const int oldCount = m_items.size();
    const int oldRow = selectedRow();
    const QString oldId = m_selectedRentalId;
    QList<RentalRecordSummary> visible = filtered(m_allItems);
    beginResetModel();
    m_items = std::move(visible);
    if (rowForId(oldId) < 0)
        m_selectedRentalId.clear();
    endResetModel();
    if (m_items.size() != oldCount)
        emit countChanged();
    if (oldId != m_selectedRentalId || oldRow != selectedRow()) {
        emit selectionChanged();
        emit selectedContractChanged();
    }
}

bool RentalListModel::selectVisibleRow(int row) {
    if (!m_snapshotAvailable || row < 0 || row >= m_items.size())
        return false;
    return selectById(m_items.at(row).rentalId);
}

bool RentalListModel::selectOldestOverdue() {
    if (!m_snapshotAvailable)
        return false;
    const QString id=oldestOverdueRentalId();
    if(id.isEmpty())return false;
    // An explicit overdue action may leave an analytics scope or history view.
    if (rowForId(id) < 0) setInsightScope({}, {}, {});
    setStatusFilter(QStringLiteral("Active"));
    return selectById(id);
}

int RentalListModel::rowForId(const QString &id) const {
    const QString normalized = id.trimmed();
    if (normalized.isEmpty())
        return -1;
    for (int row = 0; row < m_items.size(); ++row) {
        if (m_items.at(row).rentalId.compare(normalized, Qt::CaseInsensitive) == 0)
            return row;
    }
    return -1;
}

int RentalListModel::selectedRow() const {
    return rowForId(m_selectedRentalId);
}

bool RentalListModel::selectById(const QString &id) {
    if (!m_snapshotAvailable)
        return false;
    const int row = rowForId(id);
    if (row < 0)
        return false; // An unknown or hidden ID never changes current selection.
    const QString canonicalId = m_items.at(row).rentalId;
    if (canonicalId != m_selectedRentalId) {
        m_selectedRentalId = canonicalId;
        emit selectionChanged();
        emit selectedContractChanged();
    }
    return true;
}

bool RentalListModel::locateById(const QString &rentalOrVehicleId) {
    return locateForOperator(rentalOrVehicleId) == QStringLiteral("Selected");
}

QString RentalListModel::locateForOperator(const QString &rentalOrVehicleId) {
    // Do not mistake a failed read for an empty or missing ledger.
    if (!m_snapshotAvailable)
        return QStringLiteral("Unavailable");
    const QString requested = rentalOrVehicleId.trimmed();
    if (requested.isEmpty())
        return QStringLiteral("Empty");
    QString canonical;
    // An exact rental ID wins even when the same input could be a vehicle
    // identifier. Never guess which historical contract belongs to a vehicle.
    for (const auto &item : m_allItems) {
        if (item.rentalId.compare(requested, Qt::CaseInsensitive) == 0) {
            canonical = item.rentalId;
            break;
        }
    }
    if (canonical.isEmpty()) {
        for (const auto &item : m_allItems) {
            if (item.vehicleId.compare(requested, Qt::CaseInsensitive) != 0)
                continue;
            if (!canonical.isEmpty())
                return QStringLiteral("Ambiguous"); // Require a rental ID.
            canonical = item.rentalId;
        }
    }
    if (canonical.isEmpty())
        return QStringLiteral("NotFound"); // Never disturb selection/filter.
    // Explicit lookup must also reveal a record hidden by the optional
    // search text, not just an excluding lifecycle filter.
    if (rowForId(canonical) < 0 && !m_searchText.isEmpty())
        setSearchText(QString{});
    if (rowForId(canonical) < 0)
        setStatusFilter(QStringLiteral("All"));
    if (rowForId(canonical) < 0)
        setInsightScope({}, {}, {});
    return selectById(canonical)
        ? QStringLiteral("Selected") : QStringLiteral("Unavailable");
}

bool RentalListModel::locateActiveReturn(const QString &identifier) {
    if (!m_snapshotAvailable)
        return false; // Preserve cached selection for recovery, but deny actions.
    const QString id = identifier.trimmed();
    QString matchedRental;
    int matchCount = 0;
    if (!id.isEmpty()) {
        for (const auto &item : m_allItems) {
            if (item.status != RentalRecordStatus::Active)
                continue;
            if (item.rentalId.compare(id, Qt::CaseInsensitive) == 0 ||
                item.vehicleId.compare(id, Qt::CaseInsensitive) == 0) {
                matchedRental = item.rentalId;
                ++matchCount;
                if (matchCount > 1)
                    break; // Refuse ambiguous or inconsistent active records.
            }
        }
    }
    if (matchCount != 1) {
        clearSelection(); // Explicitly disarm a previously eligible return.
        return false;     // Failed lookup cannot mutate filter or storage.
    }
    // A successful explicit return lookup reveals only active contracts,
    // including those hidden by an optional read-only ID search.
    setStatusFilter(QStringLiteral("Active"));
    if (rowForId(matchedRental) < 0 && !m_searchText.isEmpty())
        setSearchText(QString{});
    if (rowForId(matchedRental) < 0)
        setInsightScope({}, {}, {});
    return selectById(matchedRental);
}

void RentalListModel::clearSelection() {
    if (m_selectedRentalId.isEmpty())
        return;
    m_selectedRentalId.clear();
    emit selectionChanged();
    emit selectedContractChanged();
}

void RentalListModel::refresh() {
    // No signals are emitted by RentalSystem when it changes. A future
    // command controller must invoke refresh() only after domain state is
    // actually committed. Model reset rebinds QML/list views to latest values.
    const int priorCount = m_items.size();
    const int priorRow = selectedRow();
    const QString priorId = m_selectedRentalId;
    // A failed SQL read must never erase a valid existing ListModel
    // snapshot or emit false post-commit metric change notifications.
    const auto loaded=m_recordsProvider ? m_recordsProvider() :
        std::optional<QList<RentalRecordSummary>>{};
    if(!loaded) {
        if(m_snapshotAvailable) {
            m_snapshotAvailable=false;
            emit snapshotAvailabilityChanged();
            emit selectedContractChanged(); // Revoke previously exposed detail.
        }
        return; // Do not reset, emit metrics, or imply an empty ledger.
    }
    const bool recovered=!m_snapshotAvailable;
    m_snapshotAvailable=true;
    QList<RentalRecordSummary> latest=std::move(*loaded);
    QList<RentalRecordSummary> visible = filtered(latest);

    beginResetModel();
    m_allItems = std::move(latest);
    m_items = std::move(visible);
    if (rowForId(priorId) < 0)
        m_selectedRentalId.clear();
    endResetModel();

    if (m_items.size() != priorCount)
        emit countChanged();
    if (priorId != m_selectedRentalId || selectedRow() != priorRow)
        emit selectionChanged();
    // Lifecycle/dates can change while the selected rental ID stays the same.
    // Force the separate contract view to rebind after authoritative refresh.
    emit selectedContractChanged();
    if(recovered)emit snapshotAvailabilityChanged();
    // Emitted only after the caller's authoritative persisted transaction
    // requests refresh(). Filters and unconfirmed previews never alter KPIs.
    emit metricsChanged();
}
