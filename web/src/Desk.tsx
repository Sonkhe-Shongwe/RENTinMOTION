import { useEffect, useRef, useState } from "react";
import type { FormEvent } from "react";
import type { Booking, BookingAction, FleetVehicle, Session } from "../shared/api";
import { api, currency, dateLabel, errorText, today, write } from "./client";
import { bookingLabels, bookingStatuses, BookingStatus, ConfirmCancellation, Icon, VehiclePhoto } from "./Design";

const actionLabels = { "check-out": "Check out vehicle", return: "Record return" };
const actionNotices = { "check-out": "Vehicle checked out.", return: "Return recorded.", cancel: "Reservation cancelled." };
type BookingFilter = Booking["status"] | "all" | "overdue";
const isOverdue = (item: Booking, date: string) => item.status === "active" && item.returnDue < date;

export function Desk({ session }: { session: Session }) {
  const [tab, setTab] = useState<"bookings" | "fleet">("bookings");
  const [status, setStatus] = useState<BookingFilter>("all");
  const [search, setSearch] = useState("");
  const [fleetSearch, setFleetSearch] = useState("");
  const [selectedId, setSelectedId] = useState("");
  const [fleetId, setFleetId] = useState("");
  const [records, setRecords] = useState<{ bookings: Booking[]; vehicles: FleetVehicle[] } | null>(null);
  const [refresh, setRefresh] = useState(0);
  const [busy, setBusy] = useState(false);
  const [refreshing, setRefreshing] = useState(true);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const detailHeading = useRef<HTMLHeadingElement>(null);
  const registerHeading = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    const controller = new AbortController();
    const options = { signal: controller.signal };
    void Promise.all([api<{ bookings: Booking[] }>("/bookings", options), api<{ vehicles: FleetVehicle[] }>("/staff/fleet", options)])
      .then(([{ bookings }, { vehicles }]) => { if (!controller.signal.aborted) setRecords({ bookings, vehicles }); })
      .catch(failure => { if (!controller.signal.aborted) setError(errorText(failure)); })
      .finally(() => { if (!controller.signal.aborted) setRefreshing(false); });
    return () => controller.abort();
  }, [refresh]);

  async function updateBooking(booking: Booking, action: BookingAction) {
    const result = await write<{ booking: Booking }>(`/bookings/${booking.id}/${action}`, {});
    setRecords(current => current && { ...current, bookings: current.bookings.map(item =>
      item.id === booking.id ? { ...item, ...result.booking } : item) });
    setNotice(actionNotices[action]);
  }

  async function transition(booking: Booking, action: "check-out" | "return") {
    setBusy(true);
    setError("");
    setNotice("");
    try {
      await updateBooking(booking, action);
      requestAnimationFrame(() => (detailHeading.current ?? registerHeading.current)?.focus({ preventScroll: true }));
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  async function saveVehicle(event: FormEvent<HTMLFormElement>, vehicle: FleetVehicle) {
    event.preventDefault();
    const fields = new FormData(event.currentTarget);
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const { vehicle: saved } = await write<{ vehicle: FleetVehicle }>(`/staff/fleet/${vehicle.id}`, {
        dailyRateCents: Math.round(Number(fields.get("rate")) * 100), listed: fields.get("listed") === "on",
      }, "PATCH");
      setRecords(current => current && { ...current, vehicles: current.vehicles.map(item => item.id === saved.id ? saved : item) });
      setNotice("Vehicle settings saved.");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  const bookings = records?.bookings ?? [];
  const vehicles = records?.vehicles ?? [];
  const currentDate = today();
  const name = (id: string) => {
    const vehicle = vehicles.find(item => item.id === id);
    return vehicle ? `${vehicle.make} ${vehicle.model}` : id;
  };
  const counts = Object.fromEntries(bookingStatuses.map(key => [key, bookings.filter(item => item.status === key).length]));
  const matching = bookings.filter(item => (status === "all" || item.status === status || (status === "overdue" && isOverdue(item, currentDate)))
    && `${item.id} ${item.customerName ?? ""} ${name(item.vehicleId)}`.toLowerCase().includes(search.trim().toLowerCase()));
  const matchingFleet = vehicles.filter(item => `${item.id} ${item.make} ${item.model}`.toLowerCase().includes(fleetSearch.trim().toLowerCase()));
  const selected = matching.find(item => item.id === selectedId) ?? matching[0];
  const vehicle = matchingFleet.find(item => item.id === fleetId) ?? matchingFleet[0];
  const bookedVehicle = selected && vehicles.find(item => item.id === selected.vehicleId);
  const checkOut = selected?.status === "reserved" && selected.pickup <= currentDate && selected.returnDue > currentDate
    && !bookings.some(item => item.vehicleId === selected.vehicleId && item.status === "active");
  const canEditFleet = session.role === "administrator" && !session.demo;
  const overdue = bookings.filter(item => isOverdue(item, currentDate)).length;
  const role = session.role === "administrator" ? "Administrator" : "Rental agent";

  function viewRegister(filter: BookingFilter) {
    setStatus(filter);
    setSearch("");
    setTab("bookings");
    requestAnimationFrame(() => registerHeading.current?.focus());
  }

  function viewDetails(select: () => void) {
    select();
    if (window.matchMedia("(max-width: 760px)").matches) {
      requestAnimationFrame(() => detailHeading.current?.focus());
    }
  }

  return <main id="main" className="desk-shell" tabIndex={-1}>
    <aside className="desk-rail">
      <div className="rail-title"><Icon name="grid" /><span>Operations</span></div>
      <nav className="desk-nav" aria-label="Rental desk sections">
        <button aria-pressed={tab === "bookings"} onClick={() => setTab("bookings")}><Icon name="clipboard" /> Bookings</button>
        <button aria-pressed={tab === "fleet"} onClick={() => setTab("fleet")}><Icon name="car" /> Fleet</button>
      </nav>
      <div className="rail-profile"><span className="profile-icon"><Icon name="key" /></span>
        <div><strong>{session.displayName}</strong><p>{role}</p></div></div>
    </aside>
    <div className="desk-workspace">
    <div className="desk-heading">
      <div><h1 id="desk-title" tabIndex={-1}>Rental desk</h1><p>{tab === "bookings" ? "Manage reservations, check-outs and returns." : "Manage fleet listing and daily rates."}</p></div>
      <div className="desk-heading-actions">
        {session.demo && <span className="mode-label">Read-only demo</span>}
        <button disabled={refreshing || busy} onClick={() => { setError(""); setRefreshing(true); setRefresh(value => value + 1); }}>
          {refreshing ? "Refreshing…" : "Refresh data"}
        </button>
      </div>
    </div>
    <section aria-label="Operational summary" className="desk-summary">
      <div className="desk-metrics">
        <button className="metric panel" onClick={() => { setFleetSearch(""); setTab("fleet"); requestAnimationFrame(() => registerHeading.current?.focus()); }} disabled={!records}>
          <Icon name="car" /><strong>{records ? vehicles.filter(item => item.listed).length : "—"}</strong><span>Listed vehicles</span>
        </button>
        <button className="metric panel" onClick={() => viewRegister("reserved")} disabled={!records}>
          <Icon name="clipboard" /><strong>{records ? counts.reserved : "—"}</strong><span>Reservations</span>
        </button>
        <button className="metric panel" onClick={() => viewRegister("active")} disabled={!records}>
          <Icon name="key" /><strong>{records ? counts.active : "—"}</strong><span>On rent</span>
        </button>
        <button className={`metric panel ${overdue ? "metric-alert" : ""}`} onClick={() => viewRegister("overdue")} disabled={!records}>
          <Icon name="layers" /><strong>{records ? overdue : "—"}</strong><span>Overdue returns</span>
        </button>
      </div>
      <div className="booking-mix panel">
        <div className="mix-heading"><h2>Booking status</h2>{records && <span>{bookings.length} total</span>}</div>
        <div className="mix-bar" aria-hidden="true">
          {bookingStatuses.filter(key => counts[key] > 0).map(key =>
            <span key={key} className={`mix-${key}`} style={{ flexGrow: counts[key] }} />)}
        </div>
        {records && bookings.length > 0 ? <ul className="mix-legend">
          {bookingStatuses.map(key => <li key={key}><span className={`mix-dot mix-${key}`} /><span>{bookingLabels[key]}</span><strong>{counts[key]}</strong></li>)}
        </ul> : <p>{records ? "No bookings yet." : "Loading status…"}</p>}
      </div>
    </section>
    {error && <p className="feedback error" role="alert">{error}</p>}
    {notice && <p className="feedback notice" role="status"><Icon name="check" /> {notice}</p>}
    {!records && !error && <p className="empty-state" role="status">Loading the rental desk…</p>}
    {records && tab === "bookings" && <div className="desk-grid">
      <section className="register panel" aria-labelledby="register-title">
        <div className="register-heading"><h2 id="register-title" tabIndex={-1} ref={registerHeading}>Booking register</h2>
          <span role="status">{matching.length} {matching.length === 1 ? "booking" : "bookings"}</span></div>
        <div className="desk-filters">
          <label><span className="visually-hidden">Search bookings</span><input type="search" value={search} onChange={event => setSearch(event.target.value)} placeholder="Vehicle, customer or reference" /></label>
          <label><span className="visually-hidden">Booking status</span><select value={status} onChange={event => setStatus(event.target.value as BookingFilter)}><option value="all">All statuses</option>
            {bookingStatuses.map(key => <option key={key} value={key}>{bookingLabels[key]}</option>)}
            <option value="overdue">Overdue returns</option></select></label>
        </div>
        {!matching.length ? <div className="empty-state"><p>{search || status !== "all" ? "No bookings match these filters." : "No bookings yet."}</p>
          {(search || status !== "all") && <button onClick={() => viewRegister("all")}>Clear filters</button>}</div>
          : <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="register-title"><table className="booking-table">
            <thead><tr><th scope="col">Vehicle / reference</th><th scope="col" className="customer-column">Customer</th><th scope="col">Rental dates</th><th scope="col">Status</th></tr></thead>
            <tbody>{matching.map(item => <tr key={item.id} className={selected?.id === item.id ? "selected-row" : ""}>
              <th scope="row"><button className="row-button" aria-pressed={selected?.id === item.id} onClick={() => viewDetails(() => setSelectedId(item.id))}>{item.vehicleName ?? name(item.vehicleId)} <small>{item.id.slice(0, 10)}</small></button></th>
              <td className="customer-column">{item.customerName ?? "—"}</td><td className="rental-dates">{dateLabel(item.pickup)}<small>to {dateLabel(item.returnDue)}</small></td>
              <td>{isOverdue(item, currentDate) ? <span className="status status-overdue">Overdue</span> : <BookingStatus status={item.status} />}</td>
            </tr>)}</tbody></table></div>}
      </section>
      {selected && <aside className="desk-detail" aria-labelledby="detail-title">
        <div className="inspector panel">
          <div className="inspector-title"><h2 id="detail-title" tabIndex={-1} ref={detailHeading}>Booking details</h2><BookingStatus status={selected.status} /></div>
          {bookedVehicle && <VehiclePhoto imageKey={bookedVehicle.imageKey} name={name(selected.vehicleId)} />}
          <h3 className="inspector-name">{selected.vehicleName ?? name(selected.vehicleId)}</h3>
          <dl>
            <div><dt>Reference</dt><dd className="reference">{selected.id}</dd></div><div><dt>Customer</dt><dd>{selected.customerName}</dd></div>
            <div><dt>Pick-up</dt><dd>{dateLabel(selected.pickup)}</dd></div><div><dt>Due back</dt><dd>{dateLabel(selected.returnDue)}</dd></div>
            <div><dt>Booked rate</dt><dd>{currency(selected.dailyRateCents)} per day</dd></div>
            {selected.checkedOutAt && <div><dt>Checked out</dt><dd>{dateLabel(selected.checkedOutAt)}</dd></div>}
            {selected.returnedAt && <div><dt>Returned</dt><dd>{dateLabel(selected.returnedAt)}</dd></div>}
          </dl>
          {!session.demo && <div className="inspector-actions">
            {selected.status === "reserved" && <><button className="primary" disabled={busy || refreshing || !checkOut} onClick={() => void transition(selected, "check-out")}>{actionLabels["check-out"]}</button>
              {!checkOut && <p>Check-out requires the scheduled pickup window and a returned vehicle.</p>}
              <ConfirmCancellation key={selected.id} label="Cancel reservation" description="This will release the reserved dates so another customer can book them."
                disabled={busy || refreshing} onConfirm={() => updateBooking(selected, "cancel")} focusAfter={() => (detailHeading.current ?? registerHeading.current)?.focus()} /></>}
            {selected.status === "active" && <button className="primary" disabled={busy || refreshing} onClick={() => void transition(selected, "return")}>{actionLabels.return}</button>}
          </div>}
        </div>
      </aside>}
    </div>}
    {records && tab === "fleet" && <div className="desk-grid">
      <section className="register panel" aria-labelledby="fleet-register">
        <div className="register-heading"><h2 id="fleet-register" tabIndex={-1} ref={registerHeading}>Fleet register</h2>
          <span role="status">{matchingFleet.length} {matchingFleet.length === 1 ? "vehicle" : "vehicles"}</span></div>
        <div className="desk-filters fleet-register-filters"><label><span className="visually-hidden">Search fleet register</span>
          <input type="search" value={fleetSearch} onChange={event => setFleetSearch(event.target.value)} placeholder="Search vehicle or reference" /></label></div>
        {!matchingFleet.length ? <div className="empty-state"><p>{fleetSearch ? "No vehicles match this search." : "No vehicles in the fleet."}</p>
          {fleetSearch && <button onClick={() => setFleetSearch("")}>Clear search</button>}</div>
          : <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="fleet-register"><table>
          <thead><tr><th scope="col">Vehicle</th><th scope="col">Daily rate</th><th scope="col">Listing</th></tr></thead>
          <tbody>{matchingFleet.map(item => <tr key={item.id} className={vehicle?.id === item.id ? "selected-row" : ""}>
            <th scope="row"><button className="row-button" aria-pressed={vehicle?.id === item.id} onClick={() => viewDetails(() => setFleetId(item.id))}>{name(item.id)} <small>{item.id}</small></button></th>
            <td>{currency(item.dailyRateCents)}</td><td><span className={`status ${item.listed ? "status-returned" : ""}`}>{item.listed ? "Listed" : "Out of service"}</span></td>
          </tr>)}</tbody>
        </table></div>}
      </section>
      {vehicle && <aside className="desk-detail" aria-labelledby="vehicle-title">
        <div className="inspector panel">
          <div className="inspector-title"><h2 id="vehicle-title" tabIndex={-1} ref={detailHeading}>Vehicle details</h2></div>
          <VehiclePhoto imageKey={vehicle.imageKey} name={name(vehicle.id)} />
          <h3 className="inspector-name">{name(vehicle.id)}</h3>
          {canEditFleet ? <form className="fleet-edit" key={`${vehicle.id}-${vehicle.dailyRateCents}-${vehicle.listed}`} onSubmit={event => void saveVehicle(event, vehicle)}>
            <label>Daily rate (ZAR)<input name="rate" type="number" min="0.01" max="100000" step="0.01" defaultValue={(vehicle.dailyRateCents / 100).toFixed(2)} required /></label>
            <label className="checkbox"><input name="listed" type="checkbox" defaultChecked={!!vehicle.listed} /> List for reservations</label>
            <button className="primary" disabled={busy || refreshing}>{busy ? "Saving…" : "Save vehicle"}</button>
          </form> : <dl><div><dt>Daily rate</dt><dd>{currency(vehicle.dailyRateCents)}</dd></div><div><dt>Listing</dt><dd>{vehicle.listed ? "Listed" : "Out of service"}</dd></div></dl>}
        </div>
      </aside>}
    </div>}
    </div>
  </main>;
}
