import { useCallback, useEffect, useState } from "react";
import type { FormEvent } from "react";
import type { Booking, DemoExperience, Role, Session, Vehicle } from "../shared/api";
import ranger from "../../assets/portfolio/ford_ranger.jpg";
import picanto from "../../assets/portfolio/kia_picanto.jpg";
import swift from "../../assets/portfolio/suzuki_swift.jpg";
import corolla from "../../assets/portfolio/toyota_corolla_cross.jpg";
import yamaha from "../../assets/portfolio/yamaha_mt07.jpg";
import honda from "../../catalogue_acquisition/batch09/images/honda_cb500f_2021.jpg";

const images: Record<string, string> = {
  ford_ranger: ranger,
  kia_picanto: picanto,
  suzuki_swift: swift,
  toyota_corolla_cross: corolla,
  yamaha_mt07: yamaha,
  honda_cb500f: honda,
};

const roles: Record<Role, string> = {
  administrator: "Administrator",
  rental_agent: "Rental agent",
  customer: "Customer",
};

const money = new Intl.NumberFormat("en-ZA", { style: "currency", currency: "ZAR", maximumFractionDigits: 0 });
const calendar = new Intl.DateTimeFormat("en-ZA", { day: "numeric", month: "short", year: "numeric", timeZone: "UTC" });

class ApiError extends Error {
  constructor(readonly status: number, message: string) { super(message); }
}

async function api<T>(path: string, options?: RequestInit): Promise<T> {
  const response = await fetch(`/api${path}`, options);
  const data: unknown = await response.json().catch(() => null);
  if (!response.ok || !data) {
    const message = data && typeof data === "object" && "message" in data ? data.message : undefined;
    throw new ApiError(response.status, typeof message === "string" ? message : "The service is temporarily unavailable.");
  }
  return data as T;
}

function post(path: string, body: unknown) {
  return api<{ session: Session | null }>(path, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

function errorText(error: unknown) {
  return error instanceof ApiError ? error.message : "The connection was interrupted. Try again.";
}

function Access({ busy, act }: { busy: boolean; act: (path: string, body: unknown) => Promise<void> }) {
  function signIn(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const { email, accessKey } = Object.fromEntries(new FormData(event.currentTarget));
    void act("/auth/login", { email, accessKey });
  }

  const openDemo = (experience: DemoExperience) => void act("/auth/demo", { experience });

  return (
    <>
      <h2 id="access-title">Sign in</h2>
      <form onSubmit={signIn}>
        <label>Email address<input name="email" type="email" autoComplete="username" maxLength={254} required /></label>
        <label>Access key<input name="accessKey" type="password" autoComplete="current-password" minLength={43} maxLength={43} required /></label>
        <button type="submit" className="primary" disabled={busy}>Sign in</button>
      </form>
      <div className="demo-options">
        <h3>Try the read-only demo</h3>
        <div className="demo-buttons">
          <button type="button" disabled={busy} onClick={() => openDemo("customer")}>Customer demo</button>
          <button type="button" disabled={busy} onClick={() => openDemo("operations")}>Rental desk demo</button>
        </div>
      </div>
    </>
  );
}

function Workspace({ session, vehicles, onExpiry }: { session: Session; vehicles: Vehicle[]; onExpiry: () => void }) {
  const [bookings, setBookings] = useState<Booking[] | null>(null);
  const [summary, setSummary] = useState<{ vehicleCount: number; bookingCount: number } | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    const controller = new AbortController();
    const options = { signal: controller.signal };
    const loadBookings = api<{ bookings: Booking[] }>("/bookings", options).then(data => setBookings(data.bookings));
    const loadSummary = session.role === "administrator"
      ? api<{ summary: NonNullable<typeof summary> }>("/admin/summary", options).then(data => setSummary(data.summary))
      : Promise.resolve();
    void Promise.all([loadBookings, loadSummary]).catch((failure: unknown) => {
      if (!controller.signal.aborted) {
        if (failure instanceof ApiError && failure.status === 401) onExpiry();
        else setError(errorText(failure));
      }
    });
    const expiry = window.setTimeout(onExpiry, Math.max(new Date(session.expiresAt).getTime() - Date.now(), 0));
    return () => {
      controller.abort();
      window.clearTimeout(expiry);
    };
  }, [session, onExpiry]);

  return (
    <section aria-labelledby="bookings-title" className="section">
      <div className="section-heading">
        <h2 id="bookings-title">{session.role === "customer" ? "My bookings" : "Bookings"}</h2>
        {summary && <p>{summary.vehicleCount} fleet vehicles · {summary.bookingCount} bookings</p>}
      </div>
      {error && <p role="alert" className="error">{error}</p>}
      {!bookings && !error && <p role="status">Loading bookings…</p>}
      {bookings?.length === 0 && <p>No bookings yet.</p>}
      {!!bookings?.length && (
        <div className="table-scroll" tabIndex={0} role="region" aria-labelledby="bookings-title">
          <table>
            <thead><tr><th scope="col">Booking</th><th scope="col">Vehicle</th><th scope="col">Pick-up</th><th scope="col">Due back</th><th scope="col">Status</th></tr></thead>
            <tbody>{bookings.map(booking => {
              const vehicle = vehicles.find(entry => entry.id === booking.vehicleId);
              return <tr key={booking.id}>
                <th scope="row">{booking.id}</th><td>{vehicle ? `${vehicle.make} ${vehicle.model}` : booking.vehicleId}</td>
                <td>{calendar.format(new Date(booking.pickup))}</td><td>{calendar.format(new Date(booking.returnDue))}</td>
                <td className="booking-status">{booking.status}</td>
              </tr>;
            })}</tbody>
          </table>
        </div>
      )}
    </section>
  );
}

export function App() {
  const [vehicles, setVehicles] = useState<Vehicle[] | null>(null);
  const [catalogueError, setCatalogueError] = useState("");
  const [session, setSession] = useState<Session | null>(null);
  const [busy, setBusy] = useState(true);
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const expire = useCallback(() => {
    setSession(null);
    setNotice("Your session has expired. Sign in to continue.");
  }, []);

  useEffect(() => {
    void api<{ vehicles: Vehicle[] }>("/catalogue")
      .then(data => setVehicles(data.vehicles)).catch(failure => setCatalogueError(errorText(failure)));
    void api<{ session: Session }>("/auth/session").then(data => setSession(data.session))
      .catch(failure => {
        if (!(failure instanceof ApiError && failure.status === 401)) setError(errorText(failure));
      }).finally(() => setBusy(false));
  }, []);

  async function act(path: string, body: unknown) {
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const result = await post(path, body);
      setSession(result.session);
      setNotice(result.session ? `Signed in as ${roles[result.session.role].toLowerCase()}.` : "Signed out.");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <a href="#main" className="skip">Skip to content</a>
      <header><div className="shell"><a href="/" className="wordmark">RENT<span>in</span>MOTION</a><a href="#fleet">Sample fleet</a></div></header>
      <main id="main" className="shell">
        <div className="intro">
          <div className="intro-copy">
            <h1>Vehicle rentals,<br />connected.</h1>
            <p>Explore the sample fleet or see how customers and the rental desk view their bookings.</p>
            <a href="#fleet" className="text-link">Browse the fleet <span aria-hidden="true">↓</span></a>
          </div>
          <section className="access" aria-labelledby="access-title" aria-busy={busy}>
            {session ? <>
              <h2 id="access-title">{session.displayName}</h2>
              <p>{roles[session.role]}{session.demo ? " · Read-only demo" : ""}</p>
              <button type="button" disabled={busy} onClick={() => void act("/auth/logout", {})}>Sign out</button>
            </> : <Access busy={busy} act={act} />}
            {notice && <p role="status" className="notice">{notice}</p>}
            {error && <p role="alert" className="error">{error}</p>}
          </section>
        </div>
        {session && <Workspace key={session.expiresAt} session={session} vehicles={vehicles ?? []} onExpiry={expire} />}
        <section id="fleet" aria-labelledby="fleet-title" className="section">
          <div className="section-heading"><h2 id="fleet-title">Sample fleet</h2><p>Daily rental rates in ZAR</p></div>
          {catalogueError && <p role="alert" className="error">{catalogueError}</p>}
          {!vehicles && !catalogueError && <p role="status">Loading the fleet…</p>}
          {vehicles?.length === 0 && <p>No fleet vehicles to display.</p>}
          <ul className="fleet">
            {vehicles?.map(vehicle => (
              <li key={vehicle.id}>
                {images[vehicle.imageKey] && <img src={images[vehicle.imageKey]} alt={`${vehicle.make} ${vehicle.model}`} width="1024" height="680" loading="lazy" />}
                <div className="vehicle-details">
                  <h3>{vehicle.make} {vehicle.model}</h3>
                  <p>{money.format(vehicle.dailyRateCents / 100)} <span>per day</span></p>
                </div>
              </li>
            ))}
          </ul>
        </section>
      </main>
      <footer className="shell">
        <p>Fictional rental portfolio. Honda CB500F image by <a href="https://commons.wikimedia.org/wiki/File:2021_Honda_CB500F.jpg">Chanokchon</a>, resized and re-encoded under <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA 4.0</a>.</p>
      </footer>
    </>
  );
}
