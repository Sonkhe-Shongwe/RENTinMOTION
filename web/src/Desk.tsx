import { useEffect, useState } from "react";
import type { FormEvent } from "react";
import type { Booking, BookingAction, FleetVehicle, Session } from "../shared/api";
import { api, currency, dateLabel, errorText, today, write } from "./client";
import { images } from "./fleet";

const statusLabels = { reserved: "Reserved", active: "On rent", returned: "Returned", cancelled: "Cancelled" };
const actionLabels: Record<BookingAction, string> = { "check-out": "Check out vehicle", return: "Record return", cancel: "Cancel reservation" };

export function Desk({ session }: { session: Session }) {
  const [tab, setTab] = useState<"bookings" | "fleet">("bookings");
  const [status, setStatus] = useState("all");
  const [search, setSearch] = useState("");
  const [selectedId, setSelectedId] = useState("");
  const [fleetId, setFleetId] = useState("");
  const [records, setRecords] = useState<{ bookings: Booking[]; vehicles: FleetVehicle[] } | null>(null);
  const [refresh, setRefresh] = useState(0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  useEffect(() => {
    const controller = new AbortController();
    const options = { signal: controller.signal };
    void Promise.all([api<{ bookings: Booking[] }>("/bookings", options), api<{ vehicles: FleetVehicle[] }>("/staff/fleet", options)])
      .then(([{ bookings }, { vehicles }]) => { if (!controller.signal.aborted) setRecords({ bookings, vehicles }); })
      .catch(failure => { if (!controller.signal.aborted) setError(errorText(failure)); });
    return () => controller.abort();
  }, [refresh]);

  async function transition(booking: Booking, action: BookingAction) {
    if (action === "cancel" && !window.confirm("Cancel this reservation? Its dates will become available again.")) return;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      await write(`/bookings/${booking.id}/${action}`, {});
      setRefresh(value => value + 1);
      setNotice({ "check-out": "Vehicle checked out.", return: "Return recorded.", cancel: "Reservation cancelled." }[action]);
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
  const name = (id: string) => {
    const vehicle = vehicles.find(item => item.id === id);
    return vehicle ? `${vehicle.make} ${vehicle.model}` : id;
  };
  const matching = bookings.filter(item => (status === "all" || item.status === status)
    && `${item.id} ${item.customerName ?? ""} ${name(item.vehicleId)}`.toLowerCase().includes(search.trim().toLowerCase()));
  const selected = matching.find(item => item.id === selectedId) ?? matching[0];
  const vehicle = vehicles.find(item => item.id === fleetId) ?? vehicles[0];
  const bookedVehicle = selected && vehicles.find(item => item.id === selected.vehicleId);
  const checkOut = selected?.status === "reserved" && selected.pickup <= today() && selected.returnDue > today()
    && !bookings.some(item => item.vehicleId === selected.vehicleId && item.status === "active");
  const canEditFleet = session.role === "administrator" && !session.demo;

  return <main id="main" className="desk-shell shell" tabIndex={-1}>
    <div className="desk-heading"><div><h1>Rental desk</h1><p>{session.displayName}{session.demo && " · Read-only demo"}</p></div>
      <button onClick={() => { setError(""); setRefresh(value => value + 1); }}>Refresh data</button></div>
    <dl className="desk-metrics">
      <div><dt>Listed vehicles</dt><dd>{records ? vehicles.filter(item => item.listed).length : "—"}</dd></div>
      <div><dt>Reservations</dt><dd>{records ? bookings.filter(item => item.status === "reserved").length : "—"}</dd></div>
      <div><dt>On rent</dt><dd>{records ? bookings.filter(item => item.status === "active").length : "—"}</dd></div>
      <div><dt>Overdue returns</dt><dd>{records ? bookings.filter(item => item.status === "active" && item.returnDue < today()).length : "—"}</dd></div>
    </dl>
    <nav className="desk-nav" aria-label="Rental desk sections">
      <button aria-pressed={tab === "bookings"} onClick={() => setTab("bookings")}>Bookings</button>
      <button aria-pressed={tab === "fleet"} onClick={() => setTab("fleet")}>Fleet</button>
    </nav>
    {error && <p className="error" role="alert">{error}</p>}
    {notice && <p className="notice" role="status">{notice}</p>}
    {!records && !error && <p role="status">Loading the rental desk…</p>}
    {records && tab === "bookings" && <div className="desk-grid">
      <section aria-labelledby="register-title">
        <h2 id="register-title">Booking register</h2>
        <div className="desk-filters">
          <label>Search bookings<input type="search" value={search} onChange={event => setSearch(event.target.value)} placeholder="Vehicle, customer, or reference" /></label>
          <label>Status<select value={status} onChange={event => setStatus(event.target.value)}><option value="all">All statuses</option>
            {Object.entries(statusLabels).map(([key, label]) => <option key={key} value={key}>{label}</option>)}</select></label>
        </div>
        {!matching.length ? <p className="empty">No bookings match these filters.</p>
          : <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="register-title"><table>
            <thead><tr><th scope="col">Vehicle</th><th scope="col">Customer</th><th scope="col">Pick-up</th><th scope="col">Status</th></tr></thead>
            <tbody>{matching.map(item => <tr key={item.id} className={selected?.id === item.id ? "selected-row" : ""}>
              <th scope="row"><button className="row-button" aria-pressed={selected?.id === item.id} onClick={() => setSelectedId(item.id)}>{name(item.vehicleId)} <small>{item.id.slice(0, 10)}</small></button></th>
              <td>{item.customerName ?? "—"}</td><td>{dateLabel(item.pickup)}</td><td><span className={`status status-${item.status}`}>{statusLabels[item.status]}</span></td>
            </tr>)}</tbody></table></div>}
      </section>
      {selected && <aside className="desk-detail" aria-labelledby="detail-title">
        <h2 id="detail-title">Booking details</h2>
        <div className="inspector">
          {bookedVehicle && <img src={images[bookedVehicle.imageKey]} alt={name(selected.vehicleId)} />}
          <div className="inspector-title"><h3>{name(selected.vehicleId)}</h3><span className={`status status-${selected.status}`}>{statusLabels[selected.status]}</span></div>
          <dl>
            <div><dt>Reference</dt><dd className="reference">{selected.id}</dd></div><div><dt>Customer</dt><dd>{selected.customerName}</dd></div>
            <div><dt>Pick-up</dt><dd>{dateLabel(selected.pickup)}</dd></div><div><dt>Due back</dt><dd>{dateLabel(selected.returnDue)}</dd></div>
            <div><dt>Booked rate</dt><dd>{currency(selected.dailyRateCents)} per day</dd></div>
            {selected.checkedOutAt && <div><dt>Checked out</dt><dd>{dateLabel(selected.checkedOutAt)}</dd></div>}
            {selected.returnedAt && <div><dt>Returned</dt><dd>{dateLabel(selected.returnedAt)}</dd></div>}
          </dl>
          {!session.demo && <div className="inspector-actions">
            {selected.status === "reserved" && <><button className="primary" disabled={busy || !checkOut} onClick={() => void transition(selected, "check-out")}>{actionLabels["check-out"]}</button>
              {!checkOut && <p>Check-out requires the scheduled pickup window and a returned vehicle.</p>}
              <button disabled={busy} onClick={() => void transition(selected, "cancel")}>{actionLabels.cancel}</button></>}
            {selected.status === "active" && <button className="primary" disabled={busy} onClick={() => void transition(selected, "return")}>{actionLabels.return}</button>}
          </div>}
        </div>
      </aside>}
    </div>}
    {records && tab === "fleet" && <div className="desk-grid">
      <section aria-labelledby="fleet-register"><h2 id="fleet-register">Fleet register</h2>
        <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="fleet-register"><table>
          <thead><tr><th scope="col">Vehicle</th><th scope="col">Daily rate</th><th scope="col">Listing</th></tr></thead>
          <tbody>{vehicles.map(item => <tr key={item.id} className={vehicle?.id === item.id ? "selected-row" : ""}>
            <th scope="row"><button className="row-button" aria-pressed={vehicle?.id === item.id} onClick={() => setFleetId(item.id)}>{name(item.id)} <small>{item.id}</small></button></th>
            <td>{currency(item.dailyRateCents)}</td><td>{item.listed ? "Listed" : "Out of service"}</td>
          </tr>)}</tbody>
        </table></div>
      </section>
      {vehicle && <aside className="desk-detail" aria-labelledby="vehicle-title"><h2 id="vehicle-title">Vehicle details</h2>
        <div className="inspector"><img src={images[vehicle.imageKey]} alt={name(vehicle.id)} />
          <div className="inspector-title"><h3>{name(vehicle.id)}</h3></div>
          {canEditFleet ? <form className="fleet-edit" key={`${vehicle.id}-${vehicle.dailyRateCents}-${vehicle.listed}`} onSubmit={event => void saveVehicle(event, vehicle)}>
            <label>Daily rate (ZAR)<input name="rate" type="number" min="0.01" max="100000" step="0.01" defaultValue={(vehicle.dailyRateCents / 100).toFixed(2)} required /></label>
            <label className="checkbox"><input name="listed" type="checkbox" defaultChecked={!!vehicle.listed} /> List for reservations</label>
            <button className="primary" disabled={busy}>Save vehicle</button>
          </form> : <dl><div><dt>Daily rate</dt><dd>{currency(vehicle.dailyRateCents)}</dd></div><div><dt>Listing</dt><dd>{vehicle.listed ? "Listed" : "Out of service"}</dd></div></dl>}
        </div>
      </aside>}
    </div>}
  </main>;
}
