import type { Booking, Vehicle } from "../shared/api";
import { getSession, login, logout, requireSession, startDemo } from "./auth";
import type { Env } from "./auth";
import { HttpError, json } from "./http";

const bookingFields = `id, vehicle_id AS vehicleId, pickup, return_due AS returnDue,
  status, daily_rate_cents AS dailyRateCents`;
const notFound = () => new HttpError(404, "not_found", "That resource was not found.");

async function handle(request: Request, env: Env): Promise<Response> {
  const { pathname } = new URL(request.url);
  const { method } = request;
  if (method === "POST") {
    switch (pathname) {
      case "/api/auth/login": return login(request, env, "browser");
      case "/api/auth/token": return login(request, env, "desktop");
      case "/api/auth/demo": return startDemo(request, env);
      case "/api/auth/logout": return logout(request, env);
    }
  }
  if (method !== "GET") throw notFound();

  switch (pathname) {
    case "/api/health": {
      const check = await env.DB.prepare("SELECT (SELECT COUNT(*) FROM vehicles) AS vehicles").first<{ vehicles: number }>();
      return json({ status: "ok", database: "d1", vehicleCount: check?.vehicles });
    }
    case "/api/catalogue": {
      const vehicles = await env.DB.prepare(`SELECT id, make, model, kind,
        daily_rate_cents AS dailyRateCents, image_key AS imageKey FROM vehicles ORDER BY make, model, id`).all<Vehicle>();
      return json({ vehicles: vehicles.results });
    }
    case "/api/auth/session": return getSession(request, env);
    case "/api/admin/summary": {
      const session = await requireSession(request, env);
      if (session.role !== "administrator") {
        throw new HttpError(403, "administrator_required", "This page requires an administrator.");
      }
      const summary = await env.DB.prepare(`SELECT (SELECT COUNT(*) FROM vehicles) AS vehicleCount,
        (SELECT COUNT(*) FROM bookings WHERE workspace = ?) AS bookingCount`).bind(session.workspace).first();
      return json({ summary });
    }
  }

  const bookingId = pathname.match(/^\/api\/bookings\/([a-zA-Z0-9-]{1,64})$/)?.[1];
  if (pathname === "/api/bookings" || bookingId) {
    const session = await requireSession(request, env);
    const scope = session.role === "customer" ? "workspace = ? AND owner_id = ?" : "workspace = ?";
    const values = session.role === "customer" ? [session.workspace, session.id] : [session.workspace];
    if (bookingId) {
      const booking = await env.DB.prepare(`SELECT ${bookingFields} FROM bookings WHERE ${scope} AND id = ?`)
        .bind(...values, bookingId).first<Booking>();
      if (!booking) throw notFound();
      return json({ booking });
    }
    const bookings = await env.DB.prepare(`SELECT ${bookingFields} FROM bookings WHERE ${scope}
      ORDER BY pickup, id LIMIT 100`).bind(...values).all<Booking>();
    return json({ bookings: bookings.results });
  }

  throw notFound();
}

export default {
  async fetch(request, env): Promise<Response> {
    try {
      return await handle(request, env);
    } catch (error) {
      if (error instanceof HttpError) return json({ error: error.code, message: error.message }, error.status);
      return json({ error: "service_unavailable", message: "The service is temporarily unavailable." }, 503);
    }
  },
} satisfies ExportedHandler<Env>;
