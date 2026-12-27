import { lazy, Suspense, useState } from "react";
import type { FleetAvailability, InsightInterval, InsightPeriod, OperationsQueue, StaffBookingFilter, StaffInsights } from "../shared/api";
import { contractLengths, insightPeriods } from "../shared/api";
import { currency, dateLabel } from "./client";
import { Icon } from "./Design";
import type { IconName } from "./Design";
import { availabilityLabels, availabilityStyles, queueLabels } from "./desk-model";
import type { BookingView, FleetView } from "./desk-model";

const TrendChart = lazy(() => import("./TrendChart"));
const formats = {
  booked: { label: "Booked value", filter: "booked" },
  returned: { label: "Returned value", filter: "returned" },
  usage: { label: "Utilisation", filter: "usage" },
  bookings: { label: "Bookings", filter: "all" },
  cancellations: { label: "Cancellations", filter: "cancelled" },
} satisfies Record<string, { label: string; filter: StaffBookingFilter }>;
export type TrendMeasure = keyof typeof formats;
const measures = Object.keys(formats) as TrendMeasure[];
const shortDate = new Intl.DateTimeFormat("en-ZA", { day: "numeric", month: "short", timeZone: "UTC" });
const formatShort = (date: string) => shortDate.format(new Date(date));
const compactRand = new Intl.NumberFormat("en-GB", { notation: "compact", maximumFractionDigits: 1 });
const compactValue = (value: number) => `R ${compactRand.format(value / 100)}`;
const countFormat = new Intl.NumberFormat("en-ZA");
const describeRange = (from: string, through: string) => from === through ? dateLabel(from) : `${formatShort(from)} – ${dateLabel(through)}`;
const queueOrder = ["overdue", "pastPickup", "upcoming"] as const;
const queueIcons = { overdue: "timer", pastPickup: "missed", upcoming: "calendar" } satisfies Record<OperationsQueue, IconName>;
const queueTones = { overdue: "danger", pastPickup: "warning", upcoming: "active" } as const;
type MetricTone = "neutral" | "active" | "warning" | "danger" | "success";

function timing(date: string, today: string) {
  const days = Math.round((Date.parse(date) - Date.parse(today)) / 86_400_000);
  if (!Number.isFinite(days)) return "";
  if (!days) return "Today";
  const length = `${Math.abs(days)} ${Math.abs(days) === 1 ? "day" : "days"}`;
  return days < 0 ? `${length} late` : `In ${length}`;
}

function measureValue(bucket: InsightInterval, measure: TrendMeasure) {
  switch (measure) {
    case "booked": return bucket.bookedValueCents;
    case "returned": return bucket.returnedValueCents;
    case "bookings": return bucket.bookingCount;
    case "cancellations": return bucket.cancellations;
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

function Trends({ data, openBookings, measure, setMeasure }: {
  data: StaffInsights; openBookings: (view: BookingView) => void;
  measure: TrendMeasure; setMeasure: (value: TrendMeasure) => void;
}) {
  const [selection, setSelection] = useState("");
  const buckets = data.intervals;
  const scope = buckets.find(item => item.from === selection) ?? buckets.at(-1);
  const cash = measure === "booked" || measure === "returned";
  const formatValue = (value: number) => cash ? currency(value) : measure === "usage" ? `${value}%` : countFormat.format(value);
  const prior = data.previous?.hasRecords ? data.previous : undefined;
  const points = buckets.map((bucket, index) => {
    const earlier = prior?.intervals[index];
    return { id: bucket.from, label: formatShort(bucket.from) + (data.period !== 7 && index === buckets.length - 1 ? "*" : ""),
      value: measureValue(bucket, measure),
      range: describeRange(bucket.from, bucket.through),
      previous: earlier && measureValue(earlier, measure), previousRange: earlier && describeRange(earlier.from, earlier.through) };
  });
  const selected = points.find(point => point.id === scope?.from);
  const description = {
    booked: "Non-cancelled rentals at their stored daily rate, grouped by scheduled pickup.",
    returned: "Contract value for returned rentals, grouped by scheduled pickup.",
    usage: "Calendar days with recorded rental activity as a share of registered vehicle-days.",
    bookings: "All scheduled pickups, including cancellations.",
    cancellations: "Cancelled bookings grouped by their scheduled pickup date.",
  };
  return <section className="panel trend-panel" aria-labelledby="trends-title">
    <div className="insights-panel-head"><div><h2 id="trends-title">Performance over time</h2><p>{describeRange(data.start, data.today)}</p></div>
      <div className="chart-key"><span>Selected period</span>{prior && <span className="prior-series">Prior period</span>}</div></div>
    <div className="segmented trend-switch" role="group" aria-label="Trend measure">
      {measures.map(key => <button key={key} aria-pressed={measure === key} onClick={() => { setMeasure(key); setSelection(""); }}>{formats[key].label}</button>)}
    </div>
    <Suspense fallback={<p className="trend-plot chart-loading" role="status">Loading chart…</p>}>
      <TrendChart points={points} formatAxis={cash ? compactValue : formatValue} formatValue={formatValue}
        selected={scope?.from} ceiling={measure === "usage" ? 100 : undefined} choose={setSelection} compare={Boolean(prior)} />
    </Suspense>
    {scope && <div className="trend-drill">
      <label>Chart interval<select value={scope.from} onChange={event => setSelection(event.target.value)}>
        {buckets.map(bucket => <option key={bucket.from} value={bucket.from}>{describeRange(bucket.from, bucket.through)}</option>)}
      </select></label>
      <div className="drill-value" aria-live="polite"><span>{formats[measure].label}</span><strong>{formatValue(selected?.value ?? 0)}</strong>
        {selected?.previous !== undefined && <span>Prior {formatValue(selected.previous)}</span>}</div>
      <button onClick={() => openBookings({ status: formats[measure].filter, from: scope.from, through: scope.through, vehicle: data.vehicle })}>View bookings <Icon name="chevron" /></button>
    </div>}
    <p className="metric-note">{description[measure]} {data.period !== 7 && "* Short interval, matched to the same number of days in the prior period. "} Today is in progress.{cash && " Values reflect contracts. Payment data is unavailable."}</p>
  </section>;
}

function OperationsQueuePanel({ data, openBookings }: { data: StaffInsights; openBookings: (view: BookingView) => void }) {
  const [queue, setQueue] = useState<OperationsQueue>(queueOrder.find(key => data.queues[key].total > 0) ?? "overdue");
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
      {queueOrder.map(key => <button key={key} aria-pressed={queue === key}
        data-tone={data.queues[key].total ? queueTones[key] : "neutral"} onClick={() => setQueue(key)}>
        <span>{queueLabels[key]}</span><strong>{data.queues[key].total}</strong></button>)}
    </div>
    {active.total ? <>
      <p className="queue-reason">{reasons[queue]}</p>
      <ul className="queue-list">{active.bookings.map(booking => {
        const date = queue === "overdue" ? booking.returnDue : booking.pickup;
        return <li key={booking.id}>
          <button onClick={() => openBookings({ bookingId: booking.id })}>
            <span className="queue-record"><Icon name={queueIcons[queue]} /><span><strong>{booking.vehicleName ?? booking.vehicleId}</strong>
              <small>{booking.id} · {queue === "overdue" ? "Due" : "Pickup"} {formatShort(date)}</small></span></span>
            <span className="queue-record-meta"><span className="timing-chip" data-tone={queueTones[queue]}>{timing(date, data.today)}</span><Icon name="chevron" /></span>
          </button>
        </li>;
      })}</ul>
      <button className="queue-open" onClick={() => openBookings({ status: queue })}>Open {queueLabels[queue].toLowerCase()} <Icon name="chevron" /></button>
    </> : <p className="queue-reason"><Icon name="check" /> {empty[queue]}</p>}
  </section>;
}

function Performance({ data, openFleet, openBookings }: {
  data: StaffInsights; openFleet: (view: FleetView) => void; openBookings: (view: BookingView) => void;
}) {
  const [sort, setSort] = useState<"bookedValueCents" | "occupiedDays" | "starts">("bookedValueCents");
  const ranking = data.vehicles.filter(vehicle => !data.vehicle || vehicle.id === data.vehicle)
    .sort((left, right) => right[sort] - left[sort] || left.id.localeCompare(right.id));
  return <section className="panel performance-panel" aria-labelledby="performance-title">
    <div className="insights-panel-head"><div><h2 id="performance-title">Vehicle performance</h2><p>{describeRange(data.start, data.today)}</p></div>
      <label><span className="visually-hidden">Rank vehicles by</span><select value={sort} onChange={event => setSort(event.target.value as typeof sort)}>
        <option value="bookedValueCents">Booked value</option><option value="occupiedDays">Recorded use</option><option value="starts">Bookings</option>
      </select></label></div>
    {!ranking.length ? <p className="empty-state">No fleet records in this workspace.</p>
      : <div className="table-scroll" role="region" aria-labelledby="performance-title" tabIndex={0}><table>
        <thead><tr><th scope="col">Vehicle</th><th scope="col" className="status-column">Today</th>
          <th scope="col" className="amount-column">Booked value</th><th scope="col" className="count-column">Share</th>
          {data.previous?.hasRecords && <th scope="col" className="amount-column">Value change</th>}
          <th scope="col" className="count-column">Utilisation</th>
          <th scope="col" className="count-column">Bookings</th></tr></thead>
        <tbody>{ranking.map(vehicle => <tr key={vehicle.id}>
          <th scope="row"><button className="row-button" onClick={() => openFleet({ vehicleId: vehicle.id })}>{vehicle.name}<small>{vehicle.id}</small></button></th>
          <td><span className={`status ${availabilityStyles[vehicle.availability]}`}>{availabilityLabels[vehicle.availability]}</span></td>
          <td className="numeric">{currency(vehicle.bookedValueCents)}</td>
          <td className="numeric">{data.summary.bookedValueCents ? percent(vehicle.bookedValueCents * 100 / data.summary.bookedValueCents) : "—"}</td>
          {data.previous?.hasRecords && <td className="numeric">{signedChange(vehicle.bookedValueCents - (vehicle.previousBookedValueCents ?? 0), currency)}</td>}
          <td className="numeric"><button className="number-link" aria-label={`Recorded use for ${vehicle.name}`}
            onClick={() => openBookings({ vehicle: vehicle.id, status: "usage", from: data.start, through: data.today })}>
            {vehicle.utilisationPercent}%</button></td><td className="numeric">{vehicle.starts}</td>
        </tr>)}</tbody>
      </table></div>}
  </section>;
}

function percent(value: number) { return `${Number(value.toFixed(1))}%`; }

function signedChange(value: number, format: (value: number) => string) {
  return `${value > 0 ? "+" : value < 0 ? "−" : ""}${format(Math.abs(value))}`;
}

type Benchmark = { detail: string; baseline?: string; direction?: "up" | "down"; tone?: MetricTone };

function compareMetric(current: number, previous: number | undefined, format: (value: number) => string,
                       rate = false, cancellation = false): Benchmark {
  if (previous === undefined) return { detail: "No prior benchmark" };
  const baseline = `Prior ${format(previous)}`;
  const change = current - previous;
  if (!change) return { detail: "No change vs prior", baseline };
  if (!rate && !previous) return { detail: "Percentage change unavailable", baseline };
  const direction = change > 0 ? "up" : "down";
  const magnitude = rate ? Math.abs(change) : Math.abs(change) * 100 / previous;
  const amount = magnitude < 0.05 ? "<0.1" : Number(magnitude.toFixed(1));
  return { detail: `${amount}${rate ? " pp" : "%"} vs prior`, baseline, direction,
    tone: cancellation ? (direction === "up" ? "warning" : "success") : "active" };
}

function KpiCard({ icon, title, value, action, benchmark }: {
  icon: IconName; title: string; value: string; action: () => void; benchmark: Benchmark;
}) {
  return <button className="insight-metric panel" data-tone={benchmark.tone ?? "neutral"} onClick={action}>
    <span className="metric-label"><span className="metric-glyph"><Icon name={icon} /></span>{title}<Icon name="chevron" /></span>
    <strong>{value}</strong>
    <small className={benchmark.direction ? "metric-delta" : ""}>{benchmark.direction && <>
      <span aria-hidden="true">{benchmark.direction === "up" ? "↑" : "↓"} </span>
      <span className="visually-hidden">{benchmark.direction === "up" ? "Up " : "Down "}</span>
    </>}{benchmark.detail}</small>
    {benchmark.baseline && <small className="metric-baseline">{benchmark.baseline}</small>}
  </button>;
}

function AvailabilityPanel({ data, openFleet }: { data: StaffInsights; openFleet: (view: FleetView) => void }) {
  const fleet = data.vehicles.filter(vehicle => !data.vehicle || vehicle.id === data.vehicle);
  const availability = (Object.keys(availabilityLabels) as FleetAvailability[]).map(status => ({
    status, total: fleet.filter(vehicle => vehicle.availability === status).length,
  }));
  return <section className="panel fleet-snapshot" aria-labelledby="fleet-snapshot-title">
    <h2 id="fleet-snapshot-title"><Icon name="car" /> Fleet availability</h2>
    <div className="snapshot-total"><strong>{data.summary.available}</strong><span>of {fleet.length} available now</span></div>
    <div className="fleet-stack" aria-hidden="true">
      {availability.filter(item => item.total > 0).map(({ status, total }) => <span key={status} className={`fleet-${status}`} style={{ flexGrow: total }} />)}
    </div>
    <div className="fleet-mix">{availability.map(({ status, total }) => <button key={status} onClick={() => openFleet({ availability: status, vehicleId: data.vehicle })}>
      <span className={`fleet-${status}`} aria-hidden="true" /><span>{availabilityLabels[status]}</span><strong>{total}</strong><Icon name="chevron" />
    </button>)}</div>
  </section>;
}

function ContractProfile({ data, openBookings }: { data: StaffInsights; openBookings: (view: BookingView) => void }) {
  const contracts = data.contracts;
  if (!contracts) return <section className="panel insight-side"><h2>Contract length</h2><p>Length analysis is unavailable on this service.</p></section>;
  return <section className="panel insight-side" aria-labelledby="contract-profile-title">
    <h2 id="contract-profile-title"><Icon name="timer" /> Contract length</h2>
    <p>{contracts.averageDays === null ? "No non-cancelled pickups in this period." : <><strong>{contracts.averageDays} days</strong> on average · {data.summary.starts} pickups</>}</p>
    <div className="duration-list">{(Object.keys(contractLengths) as (keyof typeof contractLengths)[]).map(length => {
      const count = contracts.lengths[length];
      return <button key={length} disabled={!count} onClick={() => openBookings({ from: data.start, through: data.today, vehicle: data.vehicle, status: "booked", length })}>
        <span>{contractLengths[length]}</span><span className="duration-track" aria-hidden="true"><span style={{ width: percent(data.summary.starts ? count * 100 / data.summary.starts : 0) }} /></span>
        <strong>{count}</strong>
      </button>;
    })}</div>
    <small>Scheduled days on non-cancelled contracts.</small>
  </section>;
}

export function DeskInsights({ data, openBookings, openFleet, full, measure, setMeasure }: {
  data: StaffInsights; openBookings: (view: BookingView) => void; openFleet: (view: FleetView) => void; full: boolean;
  measure: TrendMeasure; setMeasure: (value: TrendMeasure) => void;
}) {
  const total = data.summary;
  const range = { from: data.start, through: data.today, vehicle: data.vehicle };
  const prior = data.previous?.hasRecords ? data.previous : undefined;
  const readyWithoutUse = data.idleVehicleIds;
  const capacity = data.period * total.registered;
  if (!full) return <div className="intelligence operations-overview">
    <section className="insight-metrics" aria-label="Today's operations">
      <KpiCard icon="car" title="Active rentals" value={String(data.vehicles.filter(vehicle => vehicle.availability === "onRent").length)}
        benchmark={{ detail: "Vehicles currently on rent", tone: data.vehicles.some(vehicle => vehicle.availability === "onRent") ? "active" : "neutral" }} action={() => openBookings({ status: "active" })} />
      {queueOrder.map(queue => <KpiCard icon={queueIcons[queue]} title={queueLabels[queue]} value={String(data.queues[queue].total)} key={queue}
        benchmark={{ detail: queue === "overdue" ? "Follow up on returns" : queue === "pastPickup" ? "Confirm or release reservations" : "Next seven days",
          tone: data.queues[queue].total ? queueTones[queue] : "neutral" }} action={() => openBookings({ status: queue })} />)}
    </section>
    <div className="insights-columns">
      <OperationsQueuePanel data={data} openBookings={openBookings} />
      <AvailabilityPanel data={data} openFleet={openFleet} />
    </div>
  </div>;

  const metrics = [
    { icon: "contract", title: "Booked value", value: currency(total.bookedValueCents), benchmark: compareMetric(total.bookedValueCents, prior?.summary.bookedValueCents, currency), action: () => openBookings({ ...range, status: "booked" }) },
    { icon: "usage", title: "Recorded utilisation", value: percent(total.utilisationPercent), benchmark: compareMetric(total.utilisationPercent, prior?.summary.utilisationPercent, percent, true), action: () => openBookings({ ...range, status: "usage" }) },
    { icon: "calendar", title: "Scheduled pickups", value: String(total.bookingCount), benchmark: compareMetric(total.bookingCount, prior?.summary.bookingCount, String), action: () => openBookings({ ...range, status: "all" }) },
    { icon: "missed", title: "Cancellation share", value: total.bookingCount ? percent(total.cancellationPercent) : "—", benchmark: total.bookingCount ? compareMetric(total.cancellationPercent, prior?.summary.bookingCount ? prior.summary.cancellationPercent : undefined, percent, true, true) : { detail: "No scheduled pickups" }, action: () => openBookings({ ...range, status: "cancelled" }) },
  ] as const;

  return <div className="intelligence analytics-report">
    <p className="comparison-range">{prior ? `${describeRange(data.start, data.today)} · Prior ${describeRange(prior.start, prior.through)} · ${prior.summary.bookingCount} prior scheduled ${prior.summary.bookingCount === 1 ? "pickup" : "pickups"}` : "No recorded activity in the previous equivalent period."}</p>
    <section className="insight-metrics" aria-label="Key performance indicators">
      {metrics.map(metric => <KpiCard key={metric.title} {...metric} />)}
    </section>
    <Trends data={data} openBookings={openBookings} measure={measure} setMeasure={setMeasure} />
    <div className="analysis-pair">
      <ContractProfile data={data} openBookings={openBookings} />
      <section className="panel insight-side" aria-labelledby="findings-title">
        <h2 id="findings-title">Review priorities</h2>
        {readyWithoutUse?.length ? <>
          <p><strong>{readyWithoutUse.length} available {readyWithoutUse.length === 1 ? "vehicle" : "vehicles"} with no recorded use or pickups</strong></p>
          <p>Review the listing or rate and check for future demand before making a change.</p>
          <button onClick={() => openFleet({ availability: "available", withoutUse: true, vehicleId: data.vehicle })}>Review these vehicles <Icon name="chevron" /></button>
        </> : <p>{readyWithoutUse ? "Every available vehicle recorded use or a pickup in this period." : "Idle vehicle analysis is unavailable on this service."}</p>}
        {total.cancellations > 0 && <button onClick={() => openBookings({ ...range, status: "cancelled" })}>Review {total.cancellations} {total.cancellations === 1 ? "cancellation" : "cancellations"} <Icon name="chevron" /></button>}
        <p>{total.occupiedDays} of {capacity} registered vehicle-days had recorded use.</p>
      </section>
    </div>
    <Performance data={data} openFleet={openFleet} openBookings={openBookings} />
    <AvailabilityPanel data={data} openFleet={openFleet} />
  </div>;
}
