import type { Booking, BookingAction, FleetVehicle, Quote, TripDates } from "../shared/api";
import { findSession, requireSession, requireWriteSession } from "./auth";
import type { Env } from "./auth";
import { HttpError, json, notFound, readObject } from "./http";

const dayMs = 86_400_000;
const civilDate = /^\d{4}-\d{2}-\d{2}$/;
const requestIdPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
const bookingFields = `id, vehicle_id AS vehicleId, pickup, return_due AS returnDue,
  status, daily_rate_cents AS dailyRateCents, checked_out_at AS checkedOutAt, returned_at AS returnedAt`;
export const vehicleFields = `id, make, model, kind, daily_rate_cents AS dailyRateCents, image_key AS imageKey`;

export function todayInSouthAfrica() {
  return new Date(Date.now() + 2 * 60 * 60 * 1_000).toISOString().slice(0, 10);
}

export function readDate(input: unknown) {
  if (typeof input !== "string" || !civilDate.test(input)) return NaN;
  const value = Date.parse(`${input}T00:00:00Z`);
  return Number.isFinite(value) && new Date(value).toISOString().slice(0, 10) === input ? value : NaN;
}

function trip(input: { vehicleId: unknown; pickup: unknown; returnDue: unknown }): TripDates & { vehicleId: string; days: number } {
  const { vehicleId, pickup, returnDue } = input;
  const days = (readDate(returnDue) - readDate(pickup)) / dayMs;
  if (typeof pickup !== "string" || typeof returnDue !== "string" || !Number.isInteger(days)
    || days < 1 || days > 365 || pickup < todayInSouthAfrica()) {
    throw new HttpError(400, "invalid_dates", "Choose a pickup date from today and a return date 1–365 days later.");
  }
  if (typeof vehicleId !== "string" || !/^[a-zA-Z0-9-]{1,64}$/.test(vehicleId)) throw notFound();
  return { vehicleId, pickup, returnDue, days };
}

function requireRole(allowed: boolean) {
  if (!allowed) throw new HttpError(403, "role_required", "This action is unavailable to your role.");
}

function vehicleUnavailable() {
  return new HttpError(409, "vehicle_unavailable", "This vehicle is unavailable for the selected dates.");
}

export async function quote(request: Request, env: Env): Promise<Response> {
  const params = new URL(request.url).searchParams;
  const dates = trip({ vehicleId: params.get("vehicleId"), pickup: params.get("pickup"), returnDue: params.get("returnDue") });
  const session = await findSession(request, env);
  const vehicle = await env.DB.prepare(`SELECT listed, daily_rate_cents AS dailyRateCents, EXISTS (
    SELECT 1 FROM bookings WHERE workspace = ? AND vehicle_id = vehicles.id
      AND status IN ('reserved', 'active') AND pickup < ? AND return_due > ?
    ) AS booked FROM vehicles WHERE id = ?`)
    .bind(session?.workspace ?? "review", dates.returnDue, dates.pickup, dates.vehicleId)
    .first<{ listed: number; dailyRateCents: number; booked: number }>();
  if (!vehicle) throw notFound();
  if (!vehicle.listed || vehicle.booked) throw vehicleUnavailable();
  const { dailyRateCents } = vehicle;
  const result: Quote = { ...dates, dailyRateCents, totalCents: dailyRateCents * dates.days };
  return json({ quote: result });
}

export async function readBookings(request: Request, env: Env, bookingId?: string): Promise<Response> {
  const session = await requireSession(request, env);
  const customer = session.role === "customer";
  const scope = customer ? "workspace = ? AND owner_id = ?" : "workspace = ?";
  const values = customer ? [session.workspace, session.id] : [session.workspace];
  const fields = `${bookingFields}, (SELECT make || ' ' || model FROM vehicles WHERE vehicles.id = bookings.vehicle_id) AS vehicleName`
    + (customer ? "" : ", (SELECT display_name FROM accounts WHERE accounts.id = bookings.owner_id) AS customerName");
  if (bookingId) {
    const booking = await env.DB.prepare(`SELECT ${fields} FROM bookings WHERE ${scope} AND id = ?`)
      .bind(...values, bookingId).first<Booking>();
    if (!booking) throw notFound();
    return json({ booking });
  }
  // Keep the newest records in bounded responses while displaying them in schedule order.
  const bookings = await env.DB.prepare(`SELECT * FROM (
    SELECT ${fields} FROM bookings WHERE ${scope} ORDER BY pickup DESC, id DESC LIMIT 100
  ) ORDER BY pickup, id`).bind(...values).all<Booking>();
  return json({ bookings: bookings.results });
}

export async function reserve(request: Request, env: Env): Promise<Response> {
  const session = await requireWriteSession(request, env);
  requireRole(session.role === "customer");
  const { vehicleId, pickup, returnDue, dailyRateCents, requestId } = await readObject(request);
  if (typeof requestId !== "string" || !requestIdPattern.test(requestId)
    || !Number.isSafeInteger(dailyRateCents) || Number(dailyRateCents) <= 0) {
    throw new HttpError(400, "invalid_reservation", "Request a fresh quote before reserving.");
  }

  const id = `R-${requestId}`;
  const existing = env.DB.prepare(`SELECT ${bookingFields} FROM bookings WHERE id = ? AND workspace = ? AND owner_id = ?`)
    .bind(id, session.workspace, session.id);
  function replay(booking: Booking) {
    if (booking.vehicleId !== vehicleId || booking.pickup !== pickup || booking.returnDue !== returnDue
      || booking.dailyRateCents !== dailyRateCents) {
      throw new HttpError(409, "request_reused", "Request a fresh quote before changing the reservation.");
    }
    return json({ booking });
  }
  const prior = await existing.first<Booking>();
  if (prior) return replay(prior);

  const dates = trip({ vehicleId, pickup, returnDue });
  try {
    const booking = await env.DB.prepare(`INSERT INTO bookings (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents)
      SELECT ?, ?, ?, id, ?, ?, 'reserved', daily_rate_cents
      FROM vehicles WHERE id = ? AND listed = 1 AND daily_rate_cents = ?
      ON CONFLICT (id) DO NOTHING RETURNING ${bookingFields}`)
      .bind(id, session.workspace, session.id, dates.pickup, dates.returnDue, dates.vehicleId, dailyRateCents)
      .first<Booking>();
    if (booking) return json({ booking }, 201);
  } catch (error) {
    if (!String(error).includes("booking_overlap")) throw error;
    const concurrent = await existing.first<Booking>();
    if (concurrent) return replay(concurrent);
    throw vehicleUnavailable();
  }
  const concurrent = await existing.first<Booking>();
  if (concurrent) return replay(concurrent);
  throw new HttpError(409, "quote_changed", "The vehicle or rate changed. Request a fresh quote.");
}

export async function changeBooking(request: Request, env: Env, id: string, action: BookingAction): Promise<Response> {
  const session = await requireWriteSession(request, env);
  const customer = session.role === "customer";
  requireRole(action === "cancel" || !customer);
  const scope = customer ? "id = ? AND workspace = ? AND owner_id = ?" : "id = ? AND workspace = ?";
  const values = customer ? [id, session.workspace, session.id] : [id, session.workspace];
  const today = todayInSouthAfrica();
  const target = { cancel: "cancelled", "check-out": "active", return: "returned" }[action];
  const update = {
    cancel: "status = 'cancelled'",
    "check-out": "status = 'active', checked_out_at = strftime('%Y-%m-%dT%H:%M:%SZ', 'now')",
    return: "status = 'returned', returned_at = strftime('%Y-%m-%dT%H:%M:%SZ', 'now')",
  }[action];
  const eligible = {
    cancel: customer ? "status = 'reserved' AND pickup >= ?" : "status = 'reserved'",
    "check-out": `status = 'reserved' AND pickup <= ? AND return_due > ? AND NOT EXISTS (
      SELECT 1 FROM bookings AS active WHERE active.workspace = bookings.workspace
        AND active.vehicle_id = bookings.vehicle_id AND active.status = 'active'
    )`,
    return: "status = 'active'",
  }[action];
  const dateArgs = action === "check-out" ? [today, today] : action === "cancel" && customer ? [today] : [];
  const changed = await env.DB.prepare(`UPDATE bookings SET ${update} WHERE ${scope} AND ${eligible} RETURNING ${bookingFields}`)
    .bind(...values, ...dateArgs).first<Booking>();
  if (changed) return json({ booking: changed });
  const current = await env.DB.prepare(`SELECT ${bookingFields} FROM bookings WHERE ${scope}`).bind(...values).first<Booking>();
  if (!current) throw notFound();
  if (current.status === target) return json({ booking: current });
  throw new HttpError(409, "invalid_transition", "This booking cannot take that action in its current state or dates.");
}

export async function staffFleet(request: Request, env: Env): Promise<Response> {
  const session = await requireSession(request, env);
  requireRole(session.role !== "customer");
  const vehicles = await env.DB.prepare(`SELECT ${vehicleFields}, listed FROM vehicles ORDER BY make, model, id`).all<FleetVehicle>();
  return json({ vehicles: vehicles.results });
}

export async function updateFleet(request: Request, env: Env, id: string): Promise<Response> {
  const session = await requireWriteSession(request, env);
  requireRole(session.role === "administrator");
  const { dailyRateCents, listed } = await readObject(request);
  if (typeof listed !== "boolean" || !Number.isSafeInteger(dailyRateCents)
    || Number(dailyRateCents) < 1 || Number(dailyRateCents) > 10_000_000) {
    throw new HttpError(400, "invalid_fleet_update", "Enter a daily rate between R0.01 and R100,000.00 and a listing status.");
  }
  const vehicle = await env.DB.prepare(`UPDATE vehicles SET daily_rate_cents = ?, listed = ? WHERE id = ? AND
    (? = 1 OR listed = 0 OR NOT EXISTS (
      SELECT 1 FROM bookings WHERE workspace = ? AND vehicle_id = vehicles.id
        AND (status = 'active' OR (status = 'reserved' AND return_due > ?))
    )) RETURNING ${vehicleFields}, listed`)
    .bind(dailyRateCents, Number(listed), id, Number(listed), session.workspace, todayInSouthAfrica()).first<FleetVehicle>();
  if (vehicle) return json({ vehicle });
  if (!await env.DB.prepare("SELECT 1 FROM vehicles WHERE id = ?").bind(id).first()) throw notFound();
  throw new HttpError(409, "fleet_has_bookings", "Complete or cancel this vehicle’s bookings before taking it out of service.");
}
