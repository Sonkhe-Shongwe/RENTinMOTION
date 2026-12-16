import { useEffect, useState } from "react";
import type { FormEvent, ReactNode } from "react";
import type { Booking, Quote, Session, Vehicle } from "../shared/api";
import { api, currency, dateLabel, errorText, today, write } from "./client";
import { images } from "./fleet";

export function Customer({ session, access }: { session: Session | null; access: ReactNode }) {
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [loadingFleet, setLoadingFleet] = useState(true);
  const [fleetError, setFleetError] = useState("");
  const [category, setCategory] = useState("all");
  const [selected, setSelected] = useState("");
  const [quote, setQuote] = useState<{ offer: Quote; requestId: string } | null>(null);
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [history, setHistory] = useState<{ session: Session; bookings: Booking[] } | null>(null);
  const [bookingError, setBookingError] = useState("");
  const [changedBooking, setChangedBooking] = useState("");
  const [cancelId, setCancelId] = useState("");
  const customer = session?.role === "customer" ? session : null;

  useEffect(() => {
    const controller = new AbortController();
    void api<{ vehicles: Vehicle[] }>("/catalogue", { signal: controller.signal })
      .then(data => setVehicles(data.vehicles))
      .catch(failure => { if (!controller.signal.aborted) setFleetError(errorText(failure)); })
      .finally(() => { if (!controller.signal.aborted) setLoadingFleet(false); });
    return () => controller.abort();
  }, []);

  useEffect(() => {
    if (!customer) return;
    const controller = new AbortController();
    const refresh = () => {
      setBookingError("");
      void api<{ bookings: Booking[] }>("/bookings", { signal: controller.signal })
        .then(data => { if (!controller.signal.aborted) setHistory({ session: customer, bookings: data.bookings }); })
        .catch(failure => { if (!controller.signal.aborted) setBookingError(errorText(failure)); });
    };
    refresh();
    return () => controller.abort();
  }, [customer, changedBooking]);

  async function getQuote(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setBusy(true);
    setError("");
    setNotice("");
    setQuote(null);
    const params = new URLSearchParams();
    new FormData(event.currentTarget).forEach((value, key) => params.append(key, String(value)));
    try {
      const { quote: offer } = await api<{ quote: Quote }>(`/quote?${params}`);
      setQuote({ offer, requestId: crypto.randomUUID() });
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  async function reserve() {
    if (!quote) return;
    setBusy(true);
    setNotice("");
    setError("");
    try {
      const { booking } = await write<{ booking: Booking }>("/bookings", { ...quote.offer, requestId: quote.requestId });
      setChangedBooking(booking.id);
      setNotice("Reservation confirmed. You can find it in My bookings.");
      setQuote(null);
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  async function cancel(booking: Booking) {
    setBusy(true);
    setBookingError("");
    try {
      const result = await write<{ booking: Booking }>(`/bookings/${booking.id}/cancel`, {});
      setHistory(current => current?.session === customer
        ? { ...current, bookings: current.bookings.map(item => item.id === booking.id ? { ...item, ...result.booking } : item) } : current);
      setCancelId("");
    } catch (failure) {
      setBookingError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  const matching = vehicles.filter(vehicle => category === "all" || vehicle.kind === category);
  const bookings = history?.session === customer ? history?.bookings : null;
  return (
    <main id="main" className="customer shell">
      <section className="hero" aria-labelledby="hero-title">
        <div className="hero-copy">
          <h1 id="hero-title">Find your<br />next drive.</h1>
          <p>Choose a vehicle, check your dates, and get a clear daily rate before you reserve.</p>
          <a className="hero-link" href="#fleet">Explore the fleet <span aria-hidden="true">↓</span></a>
        </div>
        <div className="hero-media"><img src={images.toyota_corolla_cross} alt="Silver Toyota Corolla Cross" fetchPriority="high" /></div>
      </section>

      <section id="quote" className="quote-panel" aria-labelledby="quote-heading">
        <h2 id="quote-heading">Plan your rental</h2>
        <form className="quote-form" onSubmit={getQuote} onChange={() => { setQuote(null); setNotice(""); setError(""); }}>
          <label>Vehicle<select name="vehicleId" required value={selected} onChange={event => setSelected(event.target.value)}>
            <option value="">Select a vehicle</option>
            {vehicles.map(vehicle => <option key={vehicle.id} value={vehicle.id}>{vehicle.make} {vehicle.model}</option>)}
          </select></label>
          <label>Pick-up<input name="pickup" aria-label="Pick-up" type="date" min={today()} required /></label>
          <label>Return<input name="returnDue" aria-label="Return" type="date" min={today()} required /></label>
          <button className="primary" disabled={busy || !vehicles.length}>Get a quote</button>
        </form>
        {error && <p role="alert" className="error">{error}</p>}
        {notice && <p role="status" className="notice">{notice} <a href="#bookings">View bookings</a></p>}
        {quote && <div className="quote-result" aria-live="polite">
          <div><strong>{currency(quote.offer.totalCents)}</strong><p>{quote.offer.days} {quote.offer.days === 1 ? "day" : "days"} at {currency(quote.offer.dailyRateCents)} per day</p></div>
          {customer?.demo ? <p>Sign in with a customer review account to reserve.</p>
            : customer ? <button className="primary" disabled={busy} onClick={() => void reserve()}>Reserve vehicle</button>
            : !session ? <a href="#access">Sign in to reserve</a> : <p>A customer account is required to reserve.</p>}
        </div>}
      </section>

      <section id="fleet" aria-labelledby="fleet-heading" className="section">
        <div className="section-heading"><div><h2 id="fleet-heading">Explore the fleet</h2><p>Daily rates in South African rand</p></div>
          <label className="filter-label">Vehicle type<select value={category} onChange={event => setCategory(event.target.value)}>
            <option value="all">All vehicles</option><option value="car">Cars</option><option value="motorcycle">Motorcycles</option>
          </select></label>
        </div>
        {fleetError && <p className="error" role="alert">{fleetError}</p>}
        {loadingFleet && <p role="status">Loading the fleet…</p>}
        {!matching.length && !loadingFleet && !fleetError && <p>No vehicles in this category.</p>}
        <ul className="fleet">
          {matching.map(vehicle => <li key={vehicle.id}>
            <img src={images[vehicle.imageKey]} alt={`${vehicle.make} ${vehicle.model}`} width="1024" height="680" loading="lazy" />
            <div className="vehicle-details">
              <h3>{vehicle.make} {vehicle.model}</h3>
              <p>{currency(vehicle.dailyRateCents)} <span>per day</span></p>
              <a href="#quote" aria-label={`Get a quote for ${vehicle.make} ${vehicle.model}`} onClick={() => {
                setSelected(vehicle.id); setQuote(null); setError(""); setNotice("");
              }}>Get a quote <span aria-hidden="true">↗</span></a>
            </div>
          </li>)}
        </ul>
      </section>

      {customer && <section id="bookings" className="section" aria-labelledby="booking-heading">
        <div className="section-heading"><h2 id="booking-heading">My bookings</h2></div>
        {bookingError && <p className="error" role="alert">{bookingError}</p>}
        {!bookings && !bookingError && <p role="status">Loading bookings…</p>}
        {bookings?.length === 0 && !bookingError && <p>You have no bookings yet.</p>}
        <ul className="customer-bookings">{bookings?.map(booking => <li key={booking.id}>
            <div><h3>{booking.vehicleName ?? booking.vehicleId}</h3>
              <p>{dateLabel(booking.pickup)} – {dateLabel(booking.returnDue)}</p>
              <small className="reference">{booking.id}</small></div>
            <span className={`status status-${booking.status}`}>{booking.status}</span>
            {!customer.demo && booking.status === "reserved" && booking.pickup >= today() && (cancelId === booking.id
              ? <div className="actions"><button disabled={busy} onClick={() => setCancelId("")}>Keep booking</button>
                <button className="danger" disabled={busy} onClick={() => void cancel(booking)}>Confirm cancellation</button></div>
              : <button disabled={busy} onClick={() => setCancelId(booking.id)}>Cancel booking</button>)}
          </li>)}</ul>
      </section>}
      {access}
    </main>
  );
}
