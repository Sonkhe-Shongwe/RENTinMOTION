import type { BookingAction, Vehicle } from "../shared/api";
import { getSession, login, logout, requireSession, startDemo } from "./auth";
import type { Env } from "./auth";
import { HttpError, json, notFound } from "./http";
import { changeBooking, quote, readBookings, reserve, staffFleet, updateFleet, vehicleFields } from "./operations";
import { staffBookings, staffInsights } from "./reporting";
import { accountRegister, accountSessions, deleteAccount, renameOwnAccount, updateAccount } from "./accounts";
import { recoverPassword, settings } from "./passwords";
import { timingSafeEqual } from "node:crypto";
import { Buffer } from "node:buffer";
export { PasswordVerifier } from "./password-verifier";

async function handle(request: Request, env: Env): Promise<Response> {
  const { pathname } = new URL(request.url);
  const { method } = request;
  if (pathname === "/api/auth/options" && method === "GET") return json({ passwords: !!env.PASSWORDS });
  if (pathname === "/api/auth/settings" && (method === "GET" || method === "POST")) return settings(request, env);
  if (pathname === "/api/auth/settings" && method === "PATCH") return renameOwnAccount(request, env);
  if (pathname === "/api/auth/recover" && method === "POST") return recoverPassword(request, env);
  if ((method === "GET" || method === "POST") && pathname === "/api/admin/accounts") return accountRegister(request, env);
  if ((method === "GET" || method === "POST") && pathname === "/api/auth/sessions") return accountSessions(request, env);
  const account = pathname.match(/^\/api\/admin\/accounts\/([a-zA-Z0-9-]{1,64})(?:\/(sessions|reset))?$/);
  if (account) {
    const [, id, action] = account;
    if (action === "sessions" && (method === "GET" || method === "POST")) return accountSessions(request, env, id);
    if (method === "POST" && action === "reset") return updateAccount(request, env, id, "reset");
    if (method === "PATCH" && !action) return updateAccount(request, env, id, "update");
    if (method === "DELETE" && !action) return deleteAccount(request, env, id);
  }
  if (method === "POST") {
    switch (pathname) {
      case "/api/auth/login": return login(request, env, "browser");
      case "/api/auth/token": return login(request, env, "desktop");
      case "/api/auth/demo": return startDemo(request, env);
      case "/api/auth/logout": return logout(request, env);
      case "/api/bookings": return reserve(request, env);
    }
    const transition = pathname.match(/^\/api\/bookings\/([a-zA-Z0-9-]{1,64})\/(cancel|check-out|return)$/);
    if (transition) return changeBooking(request, env, transition[1], transition[2] as BookingAction);
  }
  if (method === "PATCH") {
    const vehicleId = pathname.match(/^\/api\/staff\/fleet\/([a-zA-Z0-9-]{1,64})$/)?.[1];
    if (vehicleId) return updateFleet(request, env, vehicleId);
  }
  if (method !== "GET") throw notFound();

  switch (pathname) {
    case "/api/health": {
      const check = await env.DB.prepare("SELECT (SELECT COUNT(*) FROM vehicles) AS vehicles").first<{ vehicles: number }>();
      return json({ status: "ok", database: "d1", vehicleCount: check?.vehicles });
    }
    case "/api/catalogue": {
      const vehicles = await env.DB.prepare(`SELECT ${vehicleFields} FROM vehicles WHERE listed = 1 ORDER BY make, model, id`).all<Vehicle>();
      return json({ vehicles: vehicles.results });
    }
    case "/api/quote": return quote(request, env);
    case "/api/auth/session": return getSession(request, env);
    case "/api/staff/fleet": return staffFleet(request, env);
    case "/api/staff/bookings": return staffBookings(request, env);
    case "/api/staff/insights": return staffInsights(request, env);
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
  if (pathname === "/api/bookings" || bookingId) return readBookings(request, env, bookingId);

  throw notFound();
}

export default {
  async fetch(request, env): Promise<Response> {
    try {
      if (env.PILOT_PRIVATE === "1" && !env.PILOT_GATE) throw notFound();
      if (env.PILOT_GATE) {
        const supplied = Buffer.from(request.headers.get("X-RIM-Pilot") ?? "");
        const expected = Buffer.from(env.PILOT_GATE);
        if (supplied.length !== expected.length || !timingSafeEqual(supplied, expected)) throw notFound();
      }
      return await handle(request, env);
    } catch (error) {
      if (error instanceof HttpError) return json({ error: error.code, message: error.message }, error.status);
      return json({ error: "service_unavailable", message: "The service is temporarily unavailable." }, 503);
    }
  },
} satisfies ExportedHandler<Env>;
