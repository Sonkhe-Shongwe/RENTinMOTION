import { useEffect, useRef, useState } from "react";
import type { FormEvent, ReactNode } from "react";
import type { Booking, Quote, Session, Vehicle } from "../shared/api";
import { api, currency, dateLabel, errorText, today, write } from "./client";
import { BookingStatus, ConfirmCancellation, Icon, PageHeading, VehiclePhoto } from "./Design";

const categories = { all: "All vehicles", car: "Cars", motorcycle: "Motorcycles" };
type Category = keyof typeof categories;

function followingDay(date: string) {
  const selected = /^\d{4}-\d{2}-\d{2}$/.test(date) && date >= today() ? date : today();
  return new Date(Date.parse(selected) + 86_400_000).toISOString().slice(0, 10);
}

export function Customer({ session, access }: { session: Session | null; access: ReactNode }) {
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [loadingFleet, setLoadingFleet] = useState(true);
  const [fleetError, setFleetError] = useState("");
  const [category, setCategory] = useState<Category>("all");
  const [search, setSearch] = useState("");
  const [sort, setSort] = useState("name");
  const [selected, setSelected] = useState("");
  const [pickup, setPickup] = useState("");
  const [quote, setQuote] = useState<{ offer: Quote; requestId: string } | null>(null);
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [history, setHistory] = useState<{ session: Session; bookings: Booking[] } | null>(null);
  const [bookingError, setBookingError] = useState("");
  const [changedBooking, setChangedBooking] = useState("");
  const pickupField = useRef<HTMLInputElement>(null);
  const bookingHeading = useRef<HTMLHeadingElement>(null);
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
    const result = await write<{ booking: Booking }>(`/bookings/${booking.id}/cancel`, {});
    setHistory(current => current?.session === customer
      ? { ...current, bookings: current.bookings.map(item => item.id === booking.id ? { ...item, ...result.booking } : item) } : current);
  }

  function resetQuote() {
    setQuote(null);
    setNotice("");
    setError("");
  }

  function selectVehicle(id: string) {
    if (busy) return;
    setSelected(id);
    resetQuote();
    requestAnimationFrame(() => pickupField.current?.focus({ preventScroll: true }));
  }

  const matching = vehicles.filter(vehicle => (category === "all" || vehicle.kind === category)
    && `${vehicle.make} ${vehicle.model}`.toLowerCase().includes(search.trim().toLowerCase()));
  if (sort === "rate-asc") matching.sort((left, right) => left.dailyRateCents - right.dailyRateCents);
  if (sort === "rate-desc") matching.sort((left, right) => right.dailyRateCents - left.dailyRateCents);
  const quotedVehicle = quote && vehicles.find(vehicle => vehicle.id === quote.offer.vehicleId);
  const bookings = history?.session === customer ? history?.bookings : null;
  return (
    <main id="main" className="customer" tabIndex={-1}>
      <section className="hero" aria-labelledby="hero-title">
        <div className="shell hero-grid">
          <div className="hero-copy">
            <p className="context-label"><Icon name="car" /> Car &amp; motorcycle rentals</p>
            <PageHeading className="hero-heading"><h1 id="hero-title">Find your<br className="wide-break" /> next rental.</h1></PageHeading>
            <p className="hero-description">Choose a vehicle, check your dates, and see your full rental price before you book.</p>
            <a className="hero-link" href="#fleet">Explore the fleet <Icon name="chevron" /></a>
          </div>
          <div className="hero-vehicle">
            <VehiclePhoto imageKey="ford_ranger" name="Ford Ranger" className="hero-media" priority />
          </div>
        </div>
      </section>

      <div className="shell customer-content">
      <section id="quote" className="quote-panel panel" aria-labelledby="quote-heading">
        <PageHeading className="quote-heading" actions={<span>Rates in ZAR</span>}>
          <h2 id="quote-heading"><Icon name="contract" /> Plan your rental</h2>
        </PageHeading>
        <form className="quote-form" onSubmit={getQuote} onChange={resetQuote}>
          <label>Vehicle<select name="vehicleId" disabled={busy} required value={selected} onChange={event => setSelected(event.target.value)}>
            <option value="">Select a vehicle</option>
            {vehicles.map(vehicle => <option key={vehicle.id} value={vehicle.id}>{vehicle.make} {vehicle.model}</option>)}
          </select></label>
          <label>Pick-up<input name="pickup" ref={pickupField} type="date" min={today()} value={pickup}
            onChange={event => setPickup(event.target.value)} disabled={busy} required /></label>
          <label>Return<input name="returnDue" type="date" min={followingDay(pickup)} disabled={busy} required /></label>
          <button className="primary" disabled={busy || !vehicles.length}>{busy && !quote ? "Checking dates…" : "Get a quote"} <Icon name="chevron" /></button>
        </form>
        {error && <p role="alert" className="feedback error">{error}</p>}
        {notice && <p role="status" className="feedback notice"><Icon name="check" /> {notice} <a href="#bookings">View bookings</a></p>}
        {quote && <div className="quote-result" aria-live="polite">
          <div className="quote-vehicle"><strong>{quotedVehicle ? `${quotedVehicle.make} ${quotedVehicle.model}` : "Rental quote"}</strong>
            <p>{dateLabel(quote.offer.pickup)} – {dateLabel(quote.offer.returnDue)}</p></div>
          <div className="quote-total"><span>Rental total</span><strong>{currency(quote.offer.totalCents)}</strong>
            <p>{quote.offer.days} {quote.offer.days === 1 ? "day" : "days"} at {currency(quote.offer.dailyRateCents)} per day</p></div>
          {customer?.demo ? <p>Public access includes quotes and booking history. To reserve, sign in with your own customer account.</p>
            : customer ? <button className="primary" disabled={busy} onClick={() => void reserve()}>{busy ? "Reserving…" : "Reserve vehicle"}</button>
            : !session ? <a className="button-link primary" href="#access">Sign in to reserve <Icon name="chevron" /></a> : <p>A customer account is required to reserve.</p>}
        </div>}
      </section>

      <section id="fleet" aria-labelledby="fleet-heading" className="customer-section">
        <PageHeading className="section-heading" actions={!loadingFleet && !fleetError &&
          <p role="status">{matching.length} {matching.length === 1 ? "vehicle" : "vehicles"}</p>}>
          <div><h2 id="fleet-heading">Explore the fleet</h2><p>Find the right vehicle and compare daily rates.</p></div>
        </PageHeading>
        <div className="fleet-tools">
          <div className="segmented" role="group" aria-label="Vehicle type">
            {(Object.keys(categories) as Category[]).map(key =>
              <button key={key} aria-pressed={category === key} onClick={() => setCategory(key)}>{categories[key]}</button>)}
          </div>
          <div className="fleet-search">
            <label><span className="visually-hidden">Search fleet</span><input type="search" placeholder="Search make or model" value={search} onChange={event => setSearch(event.target.value)} /></label>
            <label><span className="visually-hidden">Sort fleet</span><select value={sort} onChange={event => setSort(event.target.value)}>
              <option value="name">Model name</option><option value="rate-asc">Price: low to high</option><option value="rate-desc">Price: high to low</option>
            </select></label>
          </div>
        </div>
        {fleetError && <p className="feedback error" role="alert">{fleetError}</p>}
        {loadingFleet && <p className="empty-state" role="status">Loading the fleet…</p>}
        {!matching.length && !loadingFleet && !fleetError && <div className="empty-state"><p>No vehicles match these filters.</p>
          <button onClick={() => { setCategory("all"); setSearch(""); }}>Clear filters</button></div>}
        <ul className="fleet">
          {matching.map(vehicle => <li key={vehicle.id} className="panel">
            <VehiclePhoto imageKey={vehicle.imageKey} name={`${vehicle.make} ${vehicle.model}`} />
            <div className="vehicle-details">
              <div className="vehicle-meta">
                <p className="vehicle-type">{vehicle.kind === "car" ? "Car" : "Motorcycle"}</p>
                <span className="status status-returned">Listed</span>
              </div>
              <h3>{vehicle.make} {vehicle.model}</h3>
              <div className="vehicle-rate">
                <button onClick={() => { document.getElementById("quote")?.scrollIntoView(); selectVehicle(vehicle.id); }}
                  disabled={busy} aria-label={`Get a quote for ${vehicle.make} ${vehicle.model}`}>Select <Icon name="chevron" /></button>
                <p><strong>{currency(vehicle.dailyRateCents)}</strong> <span>/ day</span></p>
              </div>
            </div>
          </li>)}
        </ul>
      </section>

      {customer && <section id="bookings" className="customer-section" aria-labelledby="booking-heading">
        <PageHeading className="section-heading"><h2 id="booking-heading" ref={bookingHeading} tabIndex={-1}>My bookings</h2></PageHeading>
        {bookingError && <p className="feedback error" role="alert">{bookingError}</p>}
        {!bookings && !bookingError && <p role="status">Loading bookings…</p>}
        {bookings?.length === 0 && !bookingError && <div className="empty-state"><p>You have no bookings yet.</p><a className="button-link" href="#fleet">Explore the fleet</a></div>}
        <ul className="customer-bookings">{bookings?.map(booking => <li key={booking.id} className="panel">
            <div className="booking-name"><Icon name="clipboard" /><div><h3>{booking.vehicleName ?? booking.vehicleId}</h3>
              <small className="reference">{booking.id}</small></div></div>
            <p className="booking-dates">{dateLabel(booking.pickup)} – {dateLabel(booking.returnDue)}</p>
            <div className="booking-status"><BookingStatus status={booking.status} /></div>
            {!customer.demo && booking.status === "reserved" && booking.pickup >= today() &&
              <div className="booking-action">
                <ConfirmCancellation label="Cancel booking" description="Your reservation will be cancelled and its dates will become available again."
                  disabled={busy} onConfirm={() => cancel(booking)} focusAfter={() => bookingHeading.current?.focus()} />
              </div>}
          </li>)}</ul>
      </section>}
      {access}
      </div>
    </main>
  );
}
