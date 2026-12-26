import { lazy, Suspense, useState } from "react";
import type { InsightInterval, InsightPeriod, OperationsQueue, StaffBookingFilter, StaffInsights } from "../shared/api";
import { insightPeriods } from "../shared/api";
import { currency, dateLabel } from "./client";
import { Icon } from "./Design";
import { availabilityLabels, availabilityStyles, queueLabels } from "./desk-model";
import type { BookingView, FleetView } from "./desk-model";

const TrendChart = lazy(() => import("./TrendChart"));
const formats = {
  booked: { label: "Booked value", filter: "booked" },
  returned: { label: "Returned value", filter: "returned" },
  usage: { label: "Utilisation", filter: "usage" },
  bookings: { label: "Bookings", filter: "all" },
} satisfies Record<string, { label: string; filter: StaffBookingFilter }>;
export type TrendMeasure = keyof typeof formats;
const measures = Object.keys(formats) as TrendMeasure[];
const shortDate = new Intl.DateTimeFormat("en-ZA", { day: "numeric", month: "short", timeZone: "UTC" });
const formatShort = (date: string) => shortDate.format(new Date(date));
const compactRand = new Intl.NumberFormat("en-GB", { notation: "compact", maximumFractionDigits: 1 });
const compactValue = (value: number) => `R ${compactRand.format(value / 100)}`;
const countFormat = new Intl.NumberFormat("en-ZA");
const describeRange = (from: string, through: string) => from === through ? dateLabel(from) : `${formatShort(from)} – ${dateLabel(through)}`;

function measureValue(bucket: InsightInterval, measure: TrendMeasure) {
  switch (measure) {
    case "booked": return bucket.bookedValueCents;
    case "returned": return bucket.returnedValueCents;
    case "bookings": return bucket.bookingCount;
    case "usage": return bucket.utilisationPercent;
  }
}

export function InsightPeriodSelect({ period, setPeriod }: { period: InsightPeriod; setPeriod: (value: InsightPeriod) => void }) {
  return <label className="report-period"><span>Reporting period</span>
    <select value={period} onChange={event => setPeriod(Number(event.target.value) as InsightPeriod)}>
      {insightPeriods.map(days => <option key={days} value={days}>Last {days} days</option>)}
    </select>
  </label>;
}

function Trends({ data, openBookings, full, measure, setMeasure }: {
  data: StaffInsights; openBookings: (view: BookingView) => void; full: boolean;
  measure: TrendMeasure; setMeasure: (value: TrendMeasure) => void;
}) {
  const [selection, setSelection] = useState("");
  const buckets = data.intervals;
  const scope = buckets.find(item => item.from === selection)
    ?? buckets.findLast(item => measureValue(item, measure) > 0) ?? buckets.at(-1);
  const cash = measure === "booked" || measure === "returned";
  const formatValue = (value: number) => cash ? currency(value) : measure === "usage" ? `${value}%` : countFormat.format(value);
  const points = buckets.map(bucket => ({ label: formatShort(bucket.from), value: measureValue(bucket, measure) }));
  const preciseValue = scope && measureValue(scope, measure);
  const description = {
    booked: "Non-cancelled rentals at their stored daily rate, grouped by scheduled pickup.",
    returned: "Contract value for returned rentals, grouped by scheduled pickup.",
    usage: "Calendar days with recorded rental activity as a share of registered vehicle-days.",
    bookings: "All scheduled pickups, including cancellations.",
  };
  return <section className={`panel trend-panel ${full ? "trend-full" : ""}`} aria-labelledby="trends-title">
    <div className="insights-panel-head"><div><h2 id="trends-title">Rental trends</h2><p>{describeRange(data.start, data.today)}</p></div></div>
    <div className="segmented trend-switch" role="group" aria-label="Trend measure">
      {measures.map(key => <button key={key} aria-pressed={measure === key} onClick={() => setMeasure(key)}>{formats[key].label}</button>)}
    </div>
    <Suspense fallback={<p className="trend-plot chart-loading" role="status">Loading chart…</p>}>
      <TrendChart points={points} format={cash ? compactValue : formatValue} selected={scope && formatShort(scope.from)} ceiling={measure === "usage" ? 100 : undefined}
        choose={label => {
          const bucket = buckets.find(item => formatShort(item.from) === label);
          if (bucket) setSelection(bucket.from);
        }} />
    </Suspense>
    {scope && <div className="trend-drill">
      <label>Chart interval<select value={scope.from} onChange={event => setSelection(event.target.value)}>
        {buckets.map(bucket => <option key={bucket.from} value={bucket.from}>{describeRange(bucket.from, bucket.through)}</option>)}
      </select></label>
      <div className="drill-value" aria-live="polite"><span>{formats[measure].label}</span><strong>{formatValue(preciseValue ?? 0)}</strong></div>
      <button onClick={() => openBookings({ status: formats[measure].filter, from: scope.from, through: scope.through })}>View bookings <Icon name="chevron" /></button>
    </div>}
    <p className="metric-note">{description[measure]} {cash && "Payment data is unavailable."}</p>
  </section>;
}

function OperationsQueuePanel({ data, openBookings }: { data: StaffInsights; openBookings: (view: BookingView) => void }) {
  const [queue, setQueue] = useState<OperationsQueue>(data.queues.overdue.total ? "overdue" : "upcoming");
  const active = data.queues[queue];
  const reasons: Record<OperationsQueue, string> = {
    overdue: "Confirm the vehicle’s location and record the return after handover.",
    pastPickup: "Check whether the customer is still collecting or whether the reservation should be cancelled.",
    upcoming: "Confirm vehicle readiness before each scheduled pickup in the next seven days.",
  };
  const empty: Record<OperationsQueue, string> = {
    overdue: "No overdue returns.", pastPickup: "No past pickups to review.", upcoming: "No pickups scheduled in the next seven days.",
  };
  return <section className="panel queue-panel" aria-labelledby="action-title">
    <div className="insights-panel-head"><div><h2 id="action-title">Operations queue</h2><p>Prioritise handovers and follow-ups</p></div></div>
    <div className="queue-tabs" role="group" aria-label="Operational alerts">
      {(Object.keys(queueLabels) as OperationsQueue[]).map(key => <button key={key} aria-pressed={queue === key}
        onClick={() => setQueue(key)}><span>{queueLabels[key]}</span><strong>{data.queues[key].total}</strong></button>)}
    </div>
    {active.total ? <>
      <p className="queue-reason">{reasons[queue]}</p>
      <ul className="queue-list">{active.bookings.map(booking => <li key={booking.id}>
        <button onClick={() => openBookings({ bookingId: booking.id })}>
          <span><strong>{booking.vehicleName ?? booking.vehicleId}</strong><small>{booking.id} · {queue === "overdue" ? "Due" : "Pickup"} {formatShort(queue === "overdue" ? booking.returnDue : booking.pickup)}</small></span>
          <Icon name="chevron" />
        </button>
      </li>)}</ul>
      <button className="queue-open" onClick={() => openBookings({ status: queue })}>Open {queueLabels[queue].toLowerCase()} <Icon name="chevron" /></button>
    </> : <p className="queue-reason"><Icon name="check" /> {empty[queue]}</p>}
  </section>;
}

function Performance({ data, openFleet, openBookings }: {
  data: StaffInsights; openFleet: (view: FleetView) => void; openBookings: (view: BookingView) => void;
}) {
  const [sort, setSort] = useState<"bookedValueCents" | "occupiedDays" | "starts">("bookedValueCents");
  const ranking = [...data.vehicles].sort((left, right) => right[sort] - left[sort] || left.id.localeCompare(right.id));
  return <section className="panel performance-panel" aria-labelledby="performance-title">
    <div className="insights-panel-head"><div><h2 id="performance-title">Vehicle performance</h2><p>{describeRange(data.start, data.today)}</p></div>
      <label><span className="visually-hidden">Rank vehicles by</span><select value={sort} onChange={event => setSort(event.target.value as typeof sort)}>
        <option value="bookedValueCents">Booked value</option><option value="occupiedDays">Recorded use</option><option value="starts">Bookings</option>
      </select></label></div>
    {!ranking.length ? <p className="empty-state">No fleet records in this workspace.</p>
      : <div className="table-scroll" role="region" aria-labelledby="performance-title" tabIndex={0}><table>
        <thead><tr><th scope="col">Vehicle</th><th scope="col" className="status-column">Today</th>
          <th scope="col" className="amount-column">Booked value</th><th scope="col" className="count-column">Utilisation</th>
          <th scope="col" className="count-column">Bookings</th></tr></thead>
        <tbody>{ranking.map(vehicle => <tr key={vehicle.id}>
          <th scope="row"><button className="row-button" onClick={() => openFleet({ vehicleId: vehicle.id })}>{vehicle.name}<small>{vehicle.id}</small></button></th>
          <td><span className={`status ${availabilityStyles[vehicle.availability]}`}>{availabilityLabels[vehicle.availability]}</span></td>
          <td className="numeric">{currency(vehicle.bookedValueCents)}</td>
          <td className="numeric"><button className="number-link" aria-label={`Recorded use for ${vehicle.name}`}
            onClick={() => openBookings({ vehicle: vehicle.id, status: "usage", from: data.start, through: data.today })}>
            {vehicle.utilisationPercent}%</button></td><td className="numeric">{vehicle.starts}</td>
        </tr>)}</tbody>
      </table></div>}
  </section>;
}

export function DeskInsights({ data, openBookings, openFleet, full, measure, setMeasure }: {
  data: StaffInsights; openBookings: (view: BookingView) => void; openFleet: (view: FleetView) => void; full: boolean;
  measure: TrendMeasure; setMeasure: (value: TrendMeasure) => void;
}) {
  const total = data.summary;
  const range = { from: data.start, through: data.today };
  const available = total.available;
  const readyWithoutStarts = total.availableWithoutStarts;
  const metrics = [
    { icon: "clipboard", title: "Booked value", value: currency(total.bookedValueCents), note: `${total.starts} non-cancelled pickups`, action: () => openBookings({ ...range, status: "booked" }) },
    { icon: "check", title: "Returned rental value", value: currency(total.returnedValueCents), note: "Contract value at scheduled pickup", action: () => openBookings({ ...range, status: "returned" }) },
    { icon: "layers", title: "Recorded utilisation", value: `${total.utilisationPercent}%`, note: `${total.occupiedDays} recorded vehicle-days`, action: () => openBookings({ ...range, status: "usage" }) },
    { icon: "car", title: "Available today", value: `${available} / ${total.registered}`, note: "Listed with no current hold", action: () => openFleet({ availability: "available" }) },
  ] as const;

  return <div className="intelligence">
    <section className="insight-metrics" aria-label="Key performance indicators">
      {metrics.map(({ icon, title, value, note, action }) => <button className="insight-metric panel" key={title} onClick={action}>
        <span className="metric-label"><Icon name={icon} /> {title} <Icon name="chevron" /></span>
        <strong>{value}</strong><small>{note}</small>
      </button>)}
    </section>
    <div className={full ? "insights-full" : "insights-columns"}>
      <Trends data={data} openBookings={openBookings} full={full} measure={measure} setMeasure={setMeasure} />
      {!full && <OperationsQueuePanel data={data} openBookings={openBookings} />}
    </div>
    {full && <>
      <div className="performance-summary">
        <button className="panel" onClick={() => openBookings({ ...range, status: "booked" })}><span>Non-cancelled pickups</span><strong>{total.starts}</strong><Icon name="chevron" /></button>
        <button className="panel" onClick={() => openBookings({ ...range, status: "cancelled" })}><span>Cancellation share</span><strong>{total.cancellationPercent}%</strong><small>{total.cancellations} of {total.bookingCount} scheduled</small></button>
      </div>
      {readyWithoutStarts.length > 0 && <section className="panel opportunity-panel" aria-label="Fleet opportunity">
        <div><h2>Available fleet with no pickups</h2><p>{readyWithoutStarts.length} of {available} available {available === 1 ? "vehicle has" : "vehicles have"} no non-cancelled pickups in this period. Review their listing and rate before making a change.</p></div>
        <button onClick={() => openFleet(readyWithoutStarts.length === 1 ? { vehicleId: readyWithoutStarts[0] } : { availability: "available" })}>
          Review available fleet <Icon name="chevron" />
        </button>
      </section>}
    </>}
    <Performance data={data} openFleet={openFleet} openBookings={openBookings} />
  </div>;
}
