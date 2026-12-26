import { useRef, useState } from "react";
import type { FormEvent } from "react";
import type { FleetAvailability, FleetVehicle, Session, StaffInsights } from "../shared/api";
import { currency, dateLabel, errorText, write } from "./client";
import { Icon, VehiclePhoto } from "./Design";
import { availabilityLabels, availabilityStyles, vehicleName } from "./desk-model";
import type { BookingView, FleetView } from "./desk-model";

type FleetSort = "name" | "rate" | "value" | "usage";
type FleetFilter = FleetAvailability | "all" | "listed";

export function FleetRegister({ session, vehicles, insights, preset, openBookings, onSaved }: {
  session: Session; vehicles: FleetVehicle[]; insights: StaffInsights | null; preset: FleetView;
  openBookings: (view: BookingView) => void; onSaved: (vehicle: FleetVehicle) => void;
}) {
  const [search, setSearch] = useState("");
  const [filter, setFilter] = useState<FleetFilter>(preset.availability ?? "all");
  const [withoutUse, setWithoutUse] = useState(Boolean(preset.withoutUse));
  const [kind, setKind] = useState("all");
  const [sort, setSort] = useState<FleetSort>("name");
  const [selectedId, setSelectedId] = useState(preset.vehicleId ?? "");
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);
  const heading = useRef<HTMLHeadingElement>(null);
  const detailHeading = useRef<HTMLHeadingElement>(null);
  const byVehicle = new Map(insights?.vehicles.map(item => [item.id, item]));
  const canEdit = session.role === "administrator" && !session.demo;

  function matchesFilter(item: FleetVehicle) {
    if (filter === "all") return true;
    if (filter === "listed") return Boolean(item.listed);
    if (filter === "outOfService") return !item.listed;
    return byVehicle.get(item.id)?.availability === filter;
  }

  const rows = vehicles.filter(item => (kind === "all" || item.kind === kind) && matchesFilter(item)
    && (!withoutUse || Boolean(insights?.idleVehicleIds?.includes(item.id)) && (!preset.vehicleId || item.id === preset.vehicleId))
    && `${item.id} ${vehicleName(item)}`.toLowerCase().includes(search.trim().toLowerCase()));
  rows.sort((left, right) => {
    if (sort === "rate") return right.dailyRateCents - left.dailyRateCents || vehicleName(left).localeCompare(vehicleName(right));
    if (sort === "value") return (byVehicle.get(right.id)?.bookedValueCents ?? 0) - (byVehicle.get(left.id)?.bookedValueCents ?? 0)
      || vehicleName(left).localeCompare(vehicleName(right));
    if (sort === "usage") return (byVehicle.get(right.id)?.occupiedDays ?? 0) - (byVehicle.get(left.id)?.occupiedDays ?? 0)
      || vehicleName(left).localeCompare(vehicleName(right));
    return vehicleName(left).localeCompare(vehicleName(right));
  });
  const selected = rows.find(item => item.id === selectedId) ?? rows[0];
  const selectedData = selected && byVehicle.get(selected.id);
  const hasFilters = filter !== "all" || kind !== "all" || Boolean(search) || withoutUse;

  async function save(event: FormEvent<HTMLFormElement>, item: FleetVehicle) {
    event.preventDefault();
    const fields = new FormData(event.currentTarget);
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const { vehicle } = await write<{ vehicle: FleetVehicle }>(`/staff/fleet/${item.id}`, {
        dailyRateCents: Math.round(Number(fields.get("rate")) * 100), listed: fields.get("listed") === "on",
      }, "PATCH");
      setNotice("Vehicle settings saved.");
      onSaved(vehicle);
      requestAnimationFrame(() => (detailHeading.current ?? heading.current)?.focus({ preventScroll: true }));
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return <>
    {error && <p className="feedback error" role="alert">{error}</p>}
    {notice && <p className="feedback notice" role="status"><Icon name="check" /> {notice}</p>}
    <div className="desk-grid operations-grid">
      <section className="register panel" aria-labelledby="fleet-register">
        <div className="register-heading"><h2 id="fleet-register" tabIndex={-1} ref={heading}>Fleet register</h2>
          <span role="status">{rows.length} {rows.length === 1 ? "vehicle" : "vehicles"}</span></div>
        <div className="desk-filters operations-filters">
          <label>Search fleet register<input type="search" value={search} placeholder="Model or vehicle ID" onChange={event => setSearch(event.target.value)} /></label>
          <label>Availability<select value={filter} onChange={event => setFilter(event.target.value as FleetFilter)}>
            <option value="all">All vehicles</option><option value="listed">Listed</option>
            {Object.entries(availabilityLabels).map(([key, label]) =>
              (insights || key === "outOfService") && <option key={key} value={key}>{label}</option>)}
          </select></label>
          <label>Vehicle type<select value={kind} onChange={event => setKind(event.target.value)}>
            <option value="all">All types</option><option value="car">Cars</option><option value="motorcycle">Motorcycles</option>
          </select></label>
          <label>Sort fleet<select value={sort} onChange={event => setSort(event.target.value as FleetSort)}>
            <option value="name">Vehicle name</option><option value="rate">Daily rate ↓</option>
            {insights && <><option value="value">Booked value ↓</option><option value="usage">Recorded use ↓</option></>}
          </select></label>
        </div>
        {withoutUse && <p className="metric-note">Available with no recorded use or pickups in this reporting period.</p>}
        {hasFilters && <div className="register-reset"><button onClick={() => {
          setFilter("all"); setKind("all"); setSearch(""); setWithoutUse(false); heading.current?.focus({ preventScroll: true });
        }}>Clear filters</button></div>}
        {rows.length === 0 ? <p className="empty-state">{hasFilters ? "No vehicles match these filters." : "No vehicles in the fleet."}</p>
          : <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="fleet-register"><table>
            <thead><tr><th scope="col">Vehicle</th><th scope="col" className="amount-column">Daily rate</th>
              <th scope="col" className="status-column">Today</th>{insights && <th scope="col" className="date-column align-end">Next pickup</th>}</tr></thead>
            <tbody>{rows.map(item => {
              const data = byVehicle.get(item.id);
              const availability = !item.listed ? "outOfService" : data?.availability;
              return <tr key={item.id} className={selected?.id === item.id ? "selected-row" : ""}>
                <th scope="row"><button className="row-button" aria-pressed={selected?.id === item.id} disabled={busy}
                  onClick={() => {
                    setSelectedId(item.id); setError("");
                    if (window.matchMedia("(max-width: 900px)").matches) requestAnimationFrame(() => detailHeading.current?.focus());
                  }}>{vehicleName(item)}<small>{item.id}</small></button></th>
                <td className="numeric">{currency(item.dailyRateCents)}</td>
                <td><span className={`status ${availability ? availabilityStyles[availability] : "status-returned"}`}>{availability ? availabilityLabels[availability] : "Listed"}</span></td>
                {insights && <td className="numeric">{data?.nextPickup ? dateLabel(data.nextPickup) : "—"}</td>}
              </tr>;
            })}</tbody>
          </table></div>}
      </section>
      {selected && <aside className="desk-detail" aria-labelledby="vehicle-title">
        <div className="inspector panel">
          <div className="inspector-title"><h2 id="vehicle-title" tabIndex={-1} ref={detailHeading}>Vehicle details</h2>
            {selectedData && <span className={`status ${availabilityStyles[selectedData.availability]}`}>{availabilityLabels[selectedData.availability]}</span>}</div>
          <VehiclePhoto imageKey={selected.imageKey} name={vehicleName(selected)} />
          <p className="inspector-photo-note">Vehicle photography is illustrative.</p>
          <h3 className="inspector-name">{vehicleName(selected)}</h3>
          {insights && selectedData && <dl className="fleet-insight">
            <div><dt>Booked value · {insights.period} days</dt><dd>{currency(selectedData.bookedValueCents)}</dd></div>
            <div><dt>Recorded use · {insights.period} days</dt><dd>{selectedData.utilisationPercent}%</dd></div>
            <div><dt>Next reserved pickup</dt><dd>{selectedData.nextPickup ? dateLabel(selectedData.nextPickup) : "None scheduled"}</dd></div>
          </dl>}
          {canEdit ? <form className="fleet-edit" key={`${selected.id}-${selected.dailyRateCents}-${selected.listed}`} onSubmit={event => void save(event, selected)}>
            <label>Daily rate (ZAR)<input name="rate" type="number" min="0.01" max="100000" step="0.01" defaultValue={(selected.dailyRateCents / 100).toFixed(2)} required disabled={busy} /></label>
            <label className="checkbox"><input name="listed" type="checkbox" defaultChecked={Boolean(selected.listed)} disabled={busy} /> List for reservations</label>
            <button className="primary" disabled={busy}>{busy ? "Saving…" : "Save vehicle"}</button>
          </form> : <dl><div><dt>Daily rate</dt><dd>{currency(selected.dailyRateCents)} per day</dd></div>
            <div><dt>Listing</dt><dd>{selected.listed ? "Listed" : "Out of service"}</dd></div></dl>}
          <div className="inspector-actions"><button disabled={busy} onClick={() => openBookings({ vehicle: selected.id })}>View vehicle bookings <Icon name="chevron" /></button></div>
        </div>
      </aside>}
    </div>
  </>;
}
