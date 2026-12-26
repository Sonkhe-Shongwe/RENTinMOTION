import { useEffect, useRef, useState } from "react";
import { contractLengths } from "../shared/api";
import type { BookingAction, ContractLength, FleetVehicle, Session, StaffBooking, StaffBookingFilter, StaffBookingPage, StaffBookingSort } from "../shared/api";
import { api, currency, dateLabel, errorText, today, write } from "./client";
import { bookingLabels, bookingStatuses, BookingStatus, ConfirmCancellation, Icon, VehiclePhoto } from "./Design";
import { queueLabels, vehicleName } from "./desk-model";
import type { BookingView } from "./desk-model";

const actionNotices = { "check-out": "Vehicle checked out.", return: "Return recorded.", cancel: "Reservation cancelled." };
const bookingFilters = { all: "All bookings", booked: "Non-cancelled pickups", usage: "Recorded rental use", ...bookingLabels, ...queueLabels };
const bookingSorts: Record<StaffBookingSort, string> = {
  pickup: "Pick-up date", returnDue: "Due date", vehicle: "Vehicle", customer: "Customer", value: "Contract value",
};

export function BookingRegister({ session, vehicles, preset, revision, invalidate, currentDay }: {
  session: Session; vehicles: FleetVehicle[]; preset: BookingView; revision: number; invalidate: () => void; currentDay: string;
}) {
  const [status, setStatus] = useState<StaffBookingFilter>(preset.status ?? "all");
  const [search, setSearch] = useState(preset.bookingId ?? "");
  const [vehicle, setVehicle] = useState(preset.vehicle ?? "");
  const [length, setLength] = useState<ContractLength | "">(preset.length ?? "");
  const [from, setFrom] = useState(preset.from ?? "");
  const [through, setThrough] = useState(preset.through ?? "");
  const [sort, setSort] = useState<StaffBookingSort>("pickup");
  const [order, setOrder] = useState("asc");
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState(preset.bookingId ?? "");
  const [result, setResult] = useState<{ key: string; page: StaffBookingPage } | null>(null);
  const [loadError, setLoadError] = useState<{ key: string; message: string } | null>(null);
  const [actionError, setActionError] = useState("");
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);
  const detailHeading = useRef<HTMLHeadingElement>(null);
  const registerHeading = useRef<HTMLHeadingElement>(null);

  const params = new URLSearchParams({ status, sort, order, page: String(page) });
  if (search.trim()) params.set("q", search.trim());
  if (vehicle) params.set("vehicle", vehicle);
  if (length) params.set("length", length);
  if (from) params.set("from", from);
  if (through) params.set("through", through);
  const query = params.toString();
  const requestKey = `${revision}:${query}`;
  const invalidRange = Boolean(from && through && from > through);
  const requestFailed = loadError?.key === requestKey;
  const pending = !invalidRange && !requestFailed && result?.key !== requestKey;
  const rows = result?.key === requestKey ? result.page.bookings : [];
  const total = result?.key === requestKey ? result.page.total : undefined;
  const pageCount = Math.max(1, Math.ceil((total ?? 0) / (result?.page.pageSize ?? 12)));
  const selected = rows.find(item => item.id === selectedId) ?? rows[0];
  const bookedVehicle = selected && vehicles.find(item => item.id === selected.vehicleId);
  const checkOut = selected?.status === "reserved" && !selected.vehicleOnRent && selected.pickup <= currentDay && selected.returnDue > currentDay;

  useEffect(() => {
    if (invalidRange) return;
    const controller = new AbortController();
    const timer = window.setTimeout(() => {
      void api<StaffBookingPage>(`/staff/bookings?${query}`, { signal: controller.signal })
        .then(data => {
          if (controller.signal.aborted) return;
          const last = Math.max(1, Math.ceil(data.total / data.pageSize));
          if (data.page > last) setPage(last);
          else {
            setResult({ key: requestKey, page: data });
            setLoadError(null);
          }
        })
        .catch(failure => {
          if (!controller.signal.aborted) setLoadError({ key: requestKey, message: errorText(failure) });
        });
    }, 170);
    return () => { window.clearTimeout(timer); controller.abort(); };
  }, [invalidRange, query, requestKey]);

  async function updateBooking(booking: StaffBooking, action: BookingAction) {
    setActionError("");
    setNotice("");
    await write(`/bookings/${booking.id}/${action}`, {});
    setNotice(actionNotices[action]);
    invalidate();
  }

  async function transition(booking: StaffBooking, action: "check-out" | "return") {
    setBusy(true);
    try {
      await updateBooking(booking, action);
      requestAnimationFrame(() => registerHeading.current?.focus({ preventScroll: true }));
    } catch (failure) {
      setActionError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  function clearFilters() {
    setStatus("all"); setSearch(""); setVehicle(""); setLength(""); setFrom(""); setThrough(""); setPage(1);
    registerHeading.current?.focus({ preventScroll: true });
  }

  function chooseBooking(id: string) {
    setSelectedId(id);
    setActionError("");
    if (window.matchMedia("(max-width: 900px)").matches) requestAnimationFrame(() => detailHeading.current?.focus());
  }

  const filtered = Boolean(search || status !== "all" || vehicle || length || from || through);
  return <>
    {notice && <p className="feedback notice" role="status"><Icon name="check" /> {notice}</p>}
    {actionError && <p className="feedback error" role="alert">{actionError}</p>}
    <div className="desk-grid operations-grid">
      <section className="register panel" aria-labelledby="register-title" aria-busy={pending}>
        <div className="register-heading"><h2 id="register-title" tabIndex={-1} ref={registerHeading}>Booking register</h2>
          <span role="status">{pending ? "Loading…" : total === undefined ? "" : `${total} ${total === 1 ? "booking" : "bookings"}`}</span></div>
        <div className="desk-filters operations-filters">
          <label>Search bookings<input type="search" maxLength={120} placeholder="Vehicle, customer or booking ID" value={search}
            onChange={event => { setSearch(event.target.value); setPage(1); }} /></label>
          <label>Booking status<select value={status} onChange={event => { setStatus(event.target.value as StaffBookingFilter); setPage(1); }}>
            {Object.entries(bookingFilters).map(([key, label]) => <option key={key} value={key}>{label}</option>)}
          </select></label>
          <label>Vehicle<select value={vehicle} onChange={event => { setVehicle(event.target.value); setPage(1); }}>
            <option value="">All vehicles</option>{vehicles.map(item => <option key={item.id} value={item.id}>{vehicleName(item)}</option>)}
          </select></label>
          {length && <label>Contract length<select value={length} onChange={event => { setLength(event.target.value as ContractLength | ""); setPage(1); }}>
            <option value="">All lengths</option>{Object.entries(contractLengths).map(([key, label]) => <option key={key} value={key}>{label}</option>)}
          </select></label>}
          <label>{status === "usage" ? "Use from" : "Pickup from"}<input type="date" value={from} onChange={event => { setFrom(event.target.value); setPage(1); }} /></label>
          <label>{status === "usage" ? "Use through" : "Pickup through"}<input type="date" value={through} onChange={event => { setThrough(event.target.value); setPage(1); }} /></label>
          <label>Sort bookings<select value={`${sort}:${order}`} onChange={event => {
            const [field, direction] = event.target.value.split(":"); setSort(field as StaffBookingSort); setOrder(direction); setPage(1);
          }}>{Object.entries(bookingSorts).flatMap(([key, label]) => [
            <option key={`${key}:asc`} value={`${key}:asc`}>{label} ↑</option>,
            <option key={`${key}:desc`} value={`${key}:desc`}>{label} ↓</option>,
          ])}</select></label>
        </div>
        {filtered && <div className="register-reset"><button onClick={clearFilters}>Clear filters</button></div>}
        {invalidRange && <p className="feedback error register-feedback" role="alert">The end date must be on or after the start date.</p>}
        {requestFailed && <div className="register-feedback"><p className="feedback error" role="alert">{loadError.message}</p><button onClick={invalidate}>Retry</button></div>}
        {pending && <p className="empty-state">Loading booking records…</p>}
        {total === 0 && <p className="empty-state">{filtered ? "No bookings match these filters." : "No bookings yet."}</p>}
        {rows.length > 0 && <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="register-title"><table className="booking-table">
          <thead><tr><th scope="col">Vehicle / booking ID</th><th scope="col" className="customer-column">Customer</th>
            <th scope="col" className="date-column">Rental dates</th><th scope="col" className="status-column">Status</th><th scope="col" className="amount-column">Contract value</th></tr></thead>
          <tbody>{rows.map(item => <tr key={item.id} className={selected?.id === item.id ? "selected-row" : ""}>
            <th scope="row"><button className="row-button" aria-pressed={selected?.id === item.id} onClick={() => chooseBooking(item.id)}>{item.vehicleName ?? item.vehicleId}<small>{item.id.slice(0, 10)}</small></button></th>
            <td className="customer-column">{item.customerName ?? "—"}</td><td className="rental-dates">{dateLabel(item.pickup)}<small>to {dateLabel(item.returnDue)}</small></td>
            <td>{item.status === "active" && item.returnDue < currentDay ? <span className="status status-overdue">Overdue</span> : <BookingStatus status={item.status} />}</td>
            <td className="numeric">{currency(item.bookedValueCents)}</td>
          </tr>)}</tbody></table></div>}
        {pageCount > 1 && <nav className="register-pagination" aria-label="Booking pages">
          <button disabled={page === 1} onClick={() => { setPage(page - 1); registerHeading.current?.focus(); }}>Previous</button>
          <span>Page {page} of {pageCount}</span>
          <button disabled={page >= pageCount} onClick={() => { setPage(page + 1); registerHeading.current?.focus(); }}>Next</button>
        </nav>}
      </section>
      {selected && <aside className="desk-detail" aria-labelledby="detail-title">
        <div className="inspector panel">
          <div className="inspector-title"><h2 id="detail-title" tabIndex={-1} ref={detailHeading}>Booking details</h2><BookingStatus status={selected.status} /></div>
          {bookedVehicle && <VehiclePhoto imageKey={bookedVehicle.imageKey} name={vehicleName(bookedVehicle)} />}
          <h3 className="inspector-name">{selected.vehicleName ?? selected.vehicleId}</h3>
          <dl>
            <div><dt>Booking ID</dt><dd className="reference">{selected.id}</dd></div><div><dt>Customer</dt><dd>{selected.customerName ?? "—"}</dd></div>
            <div><dt>Pick-up</dt><dd>{dateLabel(selected.pickup)}</dd></div><div><dt>Due back</dt><dd>{dateLabel(selected.returnDue)}</dd></div>
            <div><dt>Booked rate</dt><dd>{currency(selected.dailyRateCents)} per day</dd></div>
            <div><dt>Contract value</dt><dd>{currency(selected.bookedValueCents)}</dd></div>
            {selected.checkedOutAt && <div><dt>Checked out</dt><dd>{dateLabel(selected.checkedOutAt)}</dd></div>}
            {selected.returnedAt && <div><dt>Returned</dt><dd>{dateLabel(selected.returnedAt)}</dd></div>}
          </dl>
          {!session.demo && <div className="inspector-actions">
            {selected.status === "reserved" && <>
              <button className="primary" disabled={busy || !checkOut} onClick={() => void transition(selected, "check-out")}>Check out vehicle</button>
              {!checkOut && <p>Check-out requires the scheduled pickup window and a returned vehicle.</p>}
              <ConfirmCancellation key={selected.id} label="Cancel reservation" description="This will release the reserved dates so another customer can book them."
                disabled={busy} onConfirm={() => updateBooking(selected, "cancel")} focusAfter={() => registerHeading.current?.focus()} />
            </>}
            {selected.status === "active" && <button className="primary" disabled={busy} onClick={() => void transition(selected, "return")}>Record return</button>}
          </div>}
        </div>
      </aside>}
    </div>
  </>;
}
