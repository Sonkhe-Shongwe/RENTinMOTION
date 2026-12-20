import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFile } from "node:fs/promises";

const [urlFile, gateFile, accountsFile] = process.argv.slice(2);
assert.ok(urlFile && gateFile && accountsFile, "Pass local JSON files for the Preview URL, gate key and synthetic accounts.");
const read = async path => JSON.parse((await readFile(path, "utf8")).replace(/^\uFEFF/, ""));
const [[url], { RIM_PREVIEW_KEY: gate }, [admin, agent, customer, other]] = await Promise.all(
  [urlFile, gateFile, accountsFile].map(read),
);
const preview = new URL(url);
assert.ok(preview.protocol === "https:" && !preview.username && !preview.password && !preview.port &&
  /^[a-f0-9]{8}-rentinmotion-connected\.[a-z0-9-]+\.workers\.dev$/.test(preview.hostname),
  "Use the immutable HTTPS Preview for the RENTinMOTION Worker.");
assert.ok(typeof gate === "string" && /^[0-9a-f]{64}$/.test(gate), "Expected a locally stored Preview gate key.");
assert.ok([admin, agent, customer, other].every(account => account?.email?.endsWith(".invalid")),
  "Only the existing synthetic test accounts are permitted.");

const sessions = [];
async function check(label, path, status, { session, payload, gated = true } = {}) {
  assert.ok(path.startsWith("/") && !path.startsWith("//"));
  const browserWrite = payload !== undefined && !session?.Authorization && path !== "/api/auth/token";
  const response = await fetch(preview.origin + path, {
    method: payload === undefined ? "GET" : "POST",
    headers: {
      ...(gated && { "X-RIM-Preview-Key": gate }),
      ...(payload !== undefined && { "Content-Type": "application/json" }),
      ...(browserWrite && { Origin: preview.origin }),
      ...session,
    },
    body: payload === undefined ? undefined : JSON.stringify(payload),
    redirect: "error",
    signal: AbortSignal.timeout(20_000),
  });
  console.log(JSON.stringify({ label, status: response.status, expected: status, ray: response.headers.get("cf-ray") }));
  assert.equal(response.status, status, label);
  return response;
}

async function signIn(label, payload, role, channel) {
  const endpoint = { browser: "login", desktop: "token", demo: "demo" }[channel];
  const response = await check(`${label} signs in`, `/api/auth/${endpoint}`, 200, { payload });
  const { session, token } = await response.json();
  const cookie = response.headers.getSetCookie()[0];
  const credentials = channel === "desktop" ? { Authorization: `Bearer ${token}` } : { Cookie: cookie?.split(";")[0] };
  sessions.push({ label, credentials });
  assert.equal(session.role, role);
  assert.equal(session.demo, channel === "demo");
  if (channel === "desktop") assert.ok(typeof token === "string" && /^[0-9a-f]{64}$/.test(token));
  else assert.ok(cookie?.includes("; Secure; HttpOnly; SameSite=Strict"));
  return credentials;
}

const json = async (...args) => (await check(...args)).json();

try {
  await check("gate blocks unauthenticated HTML", "/", 404, { gated: false });
  await check("gate blocks unauthenticated API", "/api/health", 404, { gated: false });
  for (const path of ["/", "/desk"]) {
    const response = await check(`application shell ${path}`, path, 200);
    const html = await response.text();
    assert.match(html, /<title>RENTinMOTION/);
    const asset = html.match(/src="(\/assets\/[a-zA-Z0-9._-]+\.js)"/)?.[1];
    assert.ok(asset, "The hosted Vite shell references a JavaScript bundle.");
    if (path === "/") {
      await check("gate blocks unauthenticated bundle", asset, 404, { gated: false });
      const bundle = await check("application bundle", asset, 200);
      assert.match(bundle.headers.get("content-type") ?? "", /javascript/);
    }
  }
  const health = await json("hosted D1 health", "/api/health", 200);
  assert.equal(health.vehicleCount, 6);
  await check("anonymous cannot read staff analytics", "/api/staff/insights", 401);

  const customerSession = await signIn("Synthetic customer", customer, "customer", "browser");
  const otherSession = await signIn("Second synthetic customer", other, "customer", "browser");
  const staffSession = await signIn("Rental agent bearer", agent, "rental_agent", "desktop");
  const adminSession = await signIn("Administrator bearer", admin, "administrator", "desktop");
  const publicCustomer = await signIn("Customer demo", { experience: "customer" }, "customer", "demo");
  const publicOperations = await signIn("Operations demo", { experience: "operations" }, "rental_agent", "demo");
  await check("customer cannot read staff analytics", "/api/staff/insights", 403, { session: customerSession });
  await check("rental agent cannot read staff analytics", "/api/staff/insights", 403, { session: staffSession });
  const demoReport = await json("read-only demo has isolated analytics", "/api/staff/insights?days=30", 200, { session: publicOperations });
  assert.equal(demoReport.demo, true);
  assert.equal(demoReport.intervals.length, 5);
  assert.equal(demoReport.summary.returnedValueCents, demoReport.intervals.reduce((sum, row) => sum + row.returnedValueCents, 0));

  const date = offset => new Date(Date.now() + 7_200_000 + offset * 86_400_000).toISOString().slice(0, 10);
  const pickup = date(0);
  const quotePath = `/api/quote?${new URLSearchParams({ vehicleId: "C005", pickup, returnDue: date(1) })}`;
  const { quote } = await json("customer quotes today’s rental", quotePath, 200);
  const reservation = { ...quote, requestId: randomUUID() };
  await check("customer demo cannot reserve", "/api/bookings", 403, { session: publicCustomer, payload: reservation });
  const { booking } = await json("customer reserves on hosted D1", "/api/bookings", 201, { session: customerSession, payload: reservation });
  const bookingPath = `/api/bookings/${booking.id}`;
  assert.equal(booking.status, "reserved");
  await check("second customer cannot see the reservation", bookingPath, 404, { session: otherSession });
  await check("operations demo cannot see the review reservation", bookingPath, 404, { session: publicOperations });
  const registerPath = `/api/staff/bookings?${new URLSearchParams({ q: booking.id, from: pickup, through: pickup })}`;
  const register = await json("desktop bearer sees the scoped booking", registerPath, 200, { session: staffSession });
  assert.deepEqual(register.bookings.map(item => item.id), [booking.id]);
  const before = await json("administrator analytics before return", "/api/staff/insights?days=7", 200, { session: adminSession });
  const { booking: checkedOut } = await json("staff checks out through the shared API", `${bookingPath}/check-out`, 200, { session: staffSession, payload: {} });
  assert.equal(checkedOut.status, "active");
  assert.ok(checkedOut.checkedOutAt);
  await check("staff returns through the shared API", `${bookingPath}/return`, 200, { session: staffSession, payload: {} });
  const { booking: returned } = await json("customer sees the same returned booking", bookingPath, 200, { session: customerSession });
  assert.equal(returned.status, "returned");
  assert.ok(returned.checkedOutAt && returned.returnedAt);
  const after = await json("administrator analytics include the return", "/api/staff/insights?days=7", 200, { session: adminSession });
  assert.equal(after.summary.returnedValueCents - before.summary.returnedValueCents, quote.totalCents);
} finally {
  const cleanup = await Promise.allSettled(sessions.map(async ({ label, credentials }) => {
    await check(`${label} signs out`, "/api/auth/logout", 200, { session: credentials, payload: {} });
    await check(`${label} session is revoked`, "/api/auth/session", 401, { session: credentials });
  }));
  if (cleanup.some(result => result.status === "rejected")) throw new Error("One or more Preview session revocation checks failed.");
}

console.log("PASS: hosted application, fresh sessions, role isolation, shared lifecycle and reporting.");
