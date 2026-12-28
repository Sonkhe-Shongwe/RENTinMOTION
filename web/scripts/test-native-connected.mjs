import assert from "node:assert/strict";
import { execFile } from "node:child_process";
import { randomUUID } from "node:crypto";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { promisify } from "node:util";
import { southAfricanDay as date, withIsolatedReview } from "./isolated-review.mjs";

const run = promisify(execFile);
export async function seedReportingHistory(db, accounts) {
  // Keep the two dated migration fixtures outside the 30-day report on every run.
  await db.prepare("UPDATE bookings SET pickup = ?, return_due = ? WHERE workspace = 'review' AND id IN ('R-1001', 'R-1002')")
    .bind(date(45), date(49)).run();
  await db.prepare(`INSERT INTO bookings
      (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents, checked_out_at, returned_at)
      SELECT 'R-' || id, 'review', (SELECT id FROM accounts WHERE email = ? AND workspace = 'review'),
        vehicle_id, pickup, return_due, status, daily_rate_cents, checked_out_at, returned_at
      FROM bookings WHERE workspace = 'demo' AND id GLOB 'D-A*'`).bind(accounts[2].email).run();
}

async function verifyNativeJourney({ origin, accounts, application, capture, reserve, verify }) {
  async function request(path, status, options) {
    const response = await fetch(origin + path, options);
    assert.equal(response.status, status, path);
    return response;
  }
  function post(payload, cookie = "") {
    return { method: "POST", headers: { "Content-Type": "application/json", Origin: origin, ...(cookie ? { Cookie: cookie } : {}) },
      body: JSON.stringify(payload) };
  }
  const [admin, agent, customer] = accounts;
  const agentPassword = randomUUID() + " rental agent";
  const adminPassword = "Qx8!g" + randomUUID().slice(0, 5);
  const adminDisplayName = "Nandi Maseko";
  const agentSignIn = await request("/api/auth/login", 200, post(agent));
  const agentCookie = agentSignIn.headers.getSetCookie()[0].split(";")[0];
  await request("/api/auth/settings", 200, post({
    email: agent.email, currentCredential: agent.accessKey, newPassword: agentPassword,
  }, agentCookie));
  const signedIn = await request("/api/auth/login", 200, post(customer));
  const cookie = signedIn.headers.getSetCookie()[0].split(";")[0];
  const query = new URLSearchParams({ vehicleId: "C005", pickup: date(0), returnDue: date(1) });
  let booking;
  if (reserve) {
    booking = await reserve({ origin, customer });
  } else {
    const { quote } = await (await request(`/api/quote?${query}`, 200)).json();
    ({ booking } = await (await request("/api/bookings", 201, post({ ...quote, requestId: randomUUID() }, cookie))).json());
  }
  assert.equal(booking.status, "reserved");
  try {
    const result = await run(resolve(application), ["--connected-smoke"], { timeout: 90_000, env: {
      ...process.env, RIM_CONNECTED_ORIGIN: origin, RIM_SMOKE_EMAIL: admin.email,
      RIM_SMOKE_ACCESS_KEY: admin.accessKey, RIM_SMOKE_BOOKING_ID: booking.id,
      RIM_SMOKE_AGENT_EMAIL: agent.email, RIM_SMOKE_AGENT_PASSWORD: agentPassword, RIM_SMOKE_ADMIN_PASSWORD: adminPassword,
      RIM_SMOKE_DISPLAY_NAME: adminDisplayName,
      RIM_SMOKE_CAPTURE: capture ? resolve(capture) : "",
      QT_QPA_PLATFORM: process.env.QT_QPA_PLATFORM ?? (process.platform === "win32" ? "windows" : "offscreen"),
      QT_QUICK_BACKEND: "software", QT_FORCE_STDERR_LOGGING: "1",
    } });
    const warnings = result.stderr.split(/\r?\n/).filter(line => line.includes("qrc:/qt/qml/RentalStudioSpike/"));
    if (warnings.length) throw Object.assign(new Error("Native QML warnings"), { stderr: warnings.join("\n") + "\n" });
  } catch (error) {
    process.stderr.write(error.stderr ?? "");
    throw new Error(`Windows connected smoke failed (exit ${error.code ?? "unknown"}).`);
  }
  const { booking: returned } = await (await request(`/api/bookings/${booking.id}`, 200, { headers: { Cookie: cookie } })).json();
  assert.equal(returned.status, "returned");
  assert.ok(returned.checkedOutAt && returned.returnedAt);
  const { quote: updatedRate } = await (await request(`/api/quote?${new URLSearchParams({
    vehicleId: "C005", pickup: date(4), returnDue: date(5),
  })}`, 200)).json();
  assert.equal(updatedRate.dailyRateCents, 32000, "the web uses the rate committed from the desktop");
  const updatedAdmin = await request("/api/auth/login", 200, post({ email: admin.email, password: adminPassword }));
  assert.equal((await updatedAdmin.json()).session.displayName, adminDisplayName, "the web uses the display name saved from Windows");
  const adminCookie = updatedAdmin.headers.getSetCookie()[0].split(";")[0];
  await verify?.({ origin, admin, adminPassword, bookingId: booking.id, adminDisplayName });
  await request("/api/auth/logout", 200, post({}, adminCookie));
  await request("/api/auth/logout", 200, post({}, cookie));
  process.stdout.write("PASS: shared rental operations, Windows display-name editing, password enrollment, and cross-client sign-in.\n");
}

export function runNativeConnected(application, capture, { reserve, verify } = {}) {
  assert.ok(application, "Pass the Windows Qt application executable.");
  return withIsolatedReview(review => verifyNativeJourney({ ...review, application, capture, reserve, verify }), {
    seed: seedReportingHistory,
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  await runNativeConnected(process.argv[2], process.argv[3]);
}
