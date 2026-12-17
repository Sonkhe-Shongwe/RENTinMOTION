import { canReadInsights, insightPeriods } from "../shared/api";
import type { FleetAvailability, InsightDay, InsightPeriod, OperationsQueue, PeriodTotals, StaffBooking, StaffBookingPage, StaffInsights, VehicleInsight } from "../shared/api";
import { requireSession } from "./auth";
import type { Env } from "./auth";
import { HttpError, json } from "./http";
import { readDate, todayInSouthAfrica } from "./operations";

const dayMs = 86_400_000;
const addDays = (date: string, count: number) => new Date(Date.parse(date) + count * dayMs).toISOString().slice(0, 10);
const bookedValue = "(CAST(julianday(b.return_due) - julianday(b.pickup) AS INTEGER) * b.daily_rate_cents)";
const hasRecordedRental = "b.status IN ('active', 'returned') AND b.checked_out_at IS NOT NULL";
const useStart = "datetime(b.checked_out_at, '+2 hours')";
const useEnd = "datetime(b.returned_at, '+2 hours')";
const emptyTotals = (): PeriodTotals => ({ starts: 0, cancellations: 0, bookedValueCents: 0, returnedValueCents: 0, occupiedDays: 0 });

interface VehicleState { id: string; name: string; availability: FleetAvailability; nextPickup: string | null }
interface PickupTotals extends Omit<PeriodTotals, "occupiedDays"> { date: string; id: string }
interface OccupiedDay { date: string; id: string }
type QueueRow = StaffInsights["queues"][OperationsQueue]["bookings"][number] & { queue: OperationsQueue; total: number };

function totalDays(days: InsightDay[]) {
  const result = emptyTotals();
  for (const { starts, cancellations, bookedValueCents, returnedValueCents, occupiedDays } of days) {
    result.starts += starts;
    result.cancellations += cancellations;
    result.bookedValueCents += bookedValueCents;
    result.returnedValueCents += returnedValueCents;
    result.occupiedDays += occupiedDays;
  }
  return { ...result, bookingCount: result.starts + result.cancellations };
}

const usagePercent = (occupied: number, capacity: number) => capacity ? Math.round(1000 * occupied / capacity) / 10 : 0;

export async function staffInsights(request: Request, env: Env): Promise<Response> {
  const session = await requireSession(request, env);
  const demo = session.workspace === "demo";
  if (!canReadInsights(session.role, demo)) {
    throw new HttpError(403, "administrator_required", "This report requires an administrator.");
  }
  const period = Number(new URL(request.url).searchParams.get("days") ?? 30) as InsightPeriod;
  if (!insightPeriods.includes(period)) throw new HttpError(400, "invalid_period", "Choose 7, 30 or 90 days.");
  const today = todayInSouthAfrica();
  const start = addDays(today, 1 - period);
  const upcomingEnd = addDays(today, 7);
  const workspace = session.workspace;

  const [pickups, occupancy, fleet, agenda] = await env.DB.batch<unknown>([
    env.DB.prepare(`SELECT b.pickup AS date, b.vehicle_id AS id,
      SUM(CASE WHEN b.status <> 'cancelled' THEN 1 ELSE 0 END) AS starts,
      SUM(CASE WHEN b.status = 'cancelled' THEN 1 ELSE 0 END) AS cancellations,
      SUM(CASE WHEN b.status <> 'cancelled' THEN ${bookedValue} ELSE 0 END) AS bookedValueCents,
      SUM(CASE WHEN b.status = 'returned' THEN ${bookedValue} ELSE 0 END) AS returnedValueCents
      FROM bookings b WHERE b.workspace = ? AND b.pickup BETWEEN ? AND ?
      GROUP BY b.pickup, b.vehicle_id`).bind(workspace, start, today),
    env.DB.prepare(`WITH RECURSIVE calendar(date) AS (
      SELECT ? UNION ALL SELECT date(date, '+1 day') FROM calendar WHERE date < ?
    ), rental_intervals AS MATERIALIZED (
      SELECT b.vehicle_id, ${useStart} AS checkedOut, ${useEnd} AS returned
      FROM bookings b WHERE b.workspace = ? AND ${hasRecordedRental}
        AND ${useStart} < datetime(?, '+1 day') AND (b.returned_at IS NULL OR ${useEnd} > datetime(?))
    )
    SELECT DISTINCT calendar.date, rental_intervals.vehicle_id AS id FROM calendar
    JOIN rental_intervals ON checkedOut < datetime(calendar.date, '+1 day')
      AND (returned IS NULL OR returned > datetime(calendar.date))`).bind(start, today, workspace, today, start),
    env.DB.prepare(`SELECT v.id, v.make || ' ' || v.model AS name, CASE WHEN NOT v.listed THEN 'outOfService'
      WHEN EXISTS (SELECT 1 FROM bookings b WHERE b.vehicle_id = v.id AND b.workspace = ? AND b.status = 'active') THEN 'onRent'
      WHEN EXISTS (SELECT 1 FROM bookings b WHERE b.vehicle_id = v.id AND b.workspace = ? AND b.status = 'reserved'
        AND b.pickup <= ? AND b.return_due > ?) THEN 'reserved'
      ELSE 'available' END AS availability,
      (SELECT MIN(pickup) FROM bookings b WHERE b.vehicle_id = v.id AND b.workspace = ?
        AND b.status = 'reserved' AND pickup >= ?) AS nextPickup
      FROM vehicles v ORDER BY v.id`).bind(workspace, workspace, today, today, workspace, today),
    env.DB.prepare(`WITH flagged AS (
      SELECT b.id, b.vehicle_id AS vehicleId, v.make || ' ' || v.model AS vehicleName, b.pickup, b.return_due AS returnDue,
        CASE WHEN b.status = 'active' THEN 'overdue' WHEN b.pickup < ? THEN 'pastPickup' ELSE 'upcoming' END AS queue
      FROM bookings b JOIN vehicles v ON v.id = b.vehicle_id
      WHERE b.workspace = ? AND ((b.status = 'active' AND b.return_due < ?)
        OR (b.status = 'reserved' AND b.pickup < ?))
    ), ranked AS (
      SELECT *, COUNT(*) OVER (PARTITION BY queue) AS total,
        ROW_NUMBER() OVER (PARTITION BY queue ORDER BY CASE WHEN queue = 'overdue' THEN returnDue ELSE pickup END, id) AS position
      FROM flagged
    ) SELECT id, vehicleId, vehicleName, pickup, returnDue, queue, total FROM ranked WHERE position <= 4
    ORDER BY queue, position`).bind(today, workspace, today, upcomingEnd),
  ]);

  const days = Array.from({ length: period }, (_, offset): InsightDay => ({ date: addDays(start, offset), ...emptyTotals() }));
  const vehicles = (fleet.results as VehicleState[]).map((vehicle): VehicleInsight => ({ ...vehicle, ...emptyTotals(), utilisationPercent: 0 }));
  const daysByDate = new Map(days.map(day => [day.date, day]));
  const vehiclesById = new Map(vehicles.map(vehicle => [vehicle.id, vehicle]));
  for (const row of pickups.results as PickupTotals[]) {
    for (const totals of [daysByDate.get(row.date), vehiclesById.get(row.id)]) {
      if (!totals) continue;
      totals.starts += row.starts;
      totals.cancellations += row.cancellations;
      totals.bookedValueCents += row.bookedValueCents;
      totals.returnedValueCents += row.returnedValueCents;
    }
  }
  for (const row of occupancy.results as OccupiedDay[]) {
    for (const totals of [daysByDate.get(row.date), vehiclesById.get(row.id)]) {
      if (totals) totals.occupiedDays += 1;
    }
  }
  for (const vehicle of vehicles) vehicle.utilisationPercent = usagePercent(vehicle.occupiedDays, period);
  const totals = totalDays(days);
  const available = vehicles.filter(vehicle => vehicle.availability === "available");
  const summary = {
    ...totals,
    cancellationPercent: totals.bookingCount ? Math.round(100 * totals.cancellations / totals.bookingCount) : 0,
    utilisationPercent: usagePercent(totals.occupiedDays, period * vehicles.length),
    available: available.length,
    registered: vehicles.length,
    availableWithoutStarts: available.filter(vehicle => !vehicle.starts).map(vehicle => vehicle.id),
  };
  const intervalSize = period === 7 ? 1 : 7;
  const intervals = Array.from({ length: Math.ceil(days.length / intervalSize) }, (_, index) => {
    const group = days.slice(index * intervalSize, (index + 1) * intervalSize);
    const totals = totalDays(group);
    return { ...totals, from: group[0].date, through: group[group.length - 1].date,
      utilisationPercent: usagePercent(totals.occupiedDays, group.length * vehicles.length) };
  });
  const queues: StaffInsights["queues"] = {
    overdue: { total: 0, bookings: [] }, upcoming: { total: 0, bookings: [] }, pastPickup: { total: 0, bookings: [] },
  };
  for (const { queue, total, ...booking } of agenda.results as QueueRow[]) {
    queues[queue].total = total;
    queues[queue].bookings.push(booking);
  }
  return json({ start, today, period, demo, days, intervals, summary, vehicles, queues } satisfies StaffInsights);
}

const statuses = ["reserved", "active", "returned", "cancelled"];
const sortOrders = new Map([
  ["pickup", "b.pickup"], ["returnDue", "b.return_due"], ["vehicle", "v.make || ' ' || v.model COLLATE NOCASE"],
  ["customer", "a.display_name COLLATE NOCASE"], ["value", bookedValue],
]);

export async function staffBookings(request: Request, env: Env): Promise<Response> {
  const session = await requireSession(request, env);
  if (session.role === "customer") throw new HttpError(403, "role_required", "This register requires a staff account.");
  const params = new URL(request.url).searchParams;
  const filter = params.get("status") ?? "all";
  const from = params.get("from");
  const through = params.get("through");
  const search = (params.get("q") ?? "").trim();
  const vehicle = params.get("vehicle");
  const sort = sortOrders.get(params.get("sort") ?? "pickup");
  const order = params.get("order") ?? "asc";
  const page = Number(params.get("page") ?? 1);
  const pageSize = 12;
  if (!sort || !["asc", "desc"].includes(order) || !Number.isSafeInteger(page) || page < 1 || page > 1_000_000
    || (from !== null && !Number.isFinite(readDate(from))) || (through !== null && !Number.isFinite(readDate(through)))
    || (from && through && from > through) || search.length > 120 || (vehicle && !/^[a-zA-Z0-9-]{1,64}$/.test(vehicle))) {
    throw new HttpError(400, "invalid_filter", "Choose a valid search, date range or sort.");
  }
  const scope = ["b.workspace = ?"];
  const values: string[] = [session.workspace];
  const today = todayInSouthAfrica();
  if (statuses.includes(filter)) {
    scope.push("b.status = ?");
    values.push(filter);
  } else {
    switch (filter) {
      case "all": break;
      case "booked": scope.push("b.status <> 'cancelled'"); break;
      case "overdue": scope.push("b.status = 'active' AND b.return_due < ?"); values.push(today); break;
      case "upcoming": scope.push("b.status = 'reserved' AND b.pickup >= ? AND b.pickup < ?"); values.push(today, addDays(today, 7)); break;
      case "pastPickup": scope.push("b.status = 'reserved' AND b.pickup < ?"); values.push(today); break;
      case "usage": scope.push(hasRecordedRental); break;
      default: throw new HttpError(400, "invalid_filter", "Choose a booking status.");
    }
  }
  if (from) { scope.push(filter === "usage" ? `(b.returned_at IS NULL OR ${useEnd} > datetime(?))` : "b.pickup >= ?"); values.push(from); }
  if (through) { scope.push(filter === "usage" ? `${useStart} < datetime(?, '+1 day')` : "b.pickup <= ?"); values.push(through); }
  if (vehicle) { scope.push("b.vehicle_id = ?"); values.push(vehicle); }
  if (search) { scope.push("instr(lower(b.id || ' ' || v.make || ' ' || v.model || ' ' || a.display_name), lower(?)) > 0"); values.push(search); }
  const query = `FROM bookings b JOIN vehicles v ON v.id = b.vehicle_id JOIN accounts a ON a.id = b.owner_id WHERE ${scope.join(" AND ")}`;
  const [count, rows] = await env.DB.batch([
    env.DB.prepare(`SELECT COUNT(*) AS total ${query}`).bind(...values),
    env.DB.prepare(`SELECT b.id, b.vehicle_id AS vehicleId, b.pickup, b.return_due AS returnDue, b.status,
      b.daily_rate_cents AS dailyRateCents, b.checked_out_at AS checkedOutAt, b.returned_at AS returnedAt,
      v.make || ' ' || v.model AS vehicleName, a.display_name AS customerName, ${bookedValue} AS bookedValueCents,
      EXISTS (SELECT 1 FROM bookings active WHERE active.workspace = b.workspace AND active.vehicle_id = b.vehicle_id
        AND active.status = 'active') AS vehicleOnRent
      ${query} ORDER BY ${sort} ${order}, b.id LIMIT ? OFFSET ?`).bind(...values, pageSize, (page - 1) * pageSize),
  ]);
  const total = (count.results[0] as { total: number }).total;
  return json({ bookings: rows.results as StaffBooking[], total, page, pageSize } satisfies StaffBookingPage);
}
