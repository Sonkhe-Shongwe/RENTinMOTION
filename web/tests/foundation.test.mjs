import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { mkdtemp, realpath, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { after, before, test } from "node:test";
import { getPlatformProxy, unstable_dev } from "wrangler";
import { generateReviewAccounts, provisionReviewAccounts } from "../scripts/accounts.mjs";
import { bootstrapAdministrator, issueAdministratorRecovery } from "../scripts/bootstrap-admin.mjs";

let directory;
let temporaryRoot;
let worker;
let origin;
const review = generateReviewAccounts();
const expiredToken = randomBytes(32).toString("hex");
const digest = token => createHash("sha256").update(token).digest("hex");
const reportSessions = [
  ["review-admin", "review"], ["review-agent", "review"], ["review-ari", "review"], ["demo-agent", "demo"],
].map(([account, workspace]) => ({ account, workspace, token: randomBytes(32).toString("hex") }));
const reportHeaders = reportSessions.map(({ token }) => ({ Cookie: `__Host-rim-session=${token}` }));

before(async () => {
  process.env.WRANGLER_SEND_METRICS = "false";
  temporaryRoot = await realpath(tmpdir());
  directory = await mkdtemp(join(temporaryRoot, "rim-d1-test-"));
  execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "migrations", "apply", "DB",
    "--local", "--persist-to", directory], { env: { ...process.env, CI: "true" } });

  const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", persist: { path: join(directory, "v3") }, remoteBindings: false });
  try {
    const { DB } = proxy.env;
    const bootstrapHash = digest(randomBytes(32).toString("base64url"));
    assert.equal((await bootstrapAdministrator(DB, bootstrapHash)).meta.changes, 1);
    assert.equal((await bootstrapAdministrator(DB, digest(randomBytes(32).toString("base64url")))).meta.changes, 0);
    const pending = await DB.prepare(`SELECT access_key_hash, recovery_hash, recovery_expires > unixepoch() AS valid
      FROM accounts WHERE id = 'review-admin'`).first();
    assert.deepEqual(pending, { access_key_hash: null, recovery_hash: bootstrapHash, valid: 1 });
    await DB.prepare("UPDATE accounts SET recovery_hash = NULL, recovery_expires = NULL WHERE id = 'review-admin'").run();
    await provisionReviewAccounts(DB, review);
    assert.equal((await bootstrapAdministrator(DB, bootstrapHash)).meta.changes, 0);
    const recoveryHash = digest(randomBytes(32).toString("base64url"));
    assert.equal((await issueAdministratorRecovery(DB, recoveryHash, review[2].email)).meta.changes, 0);
    assert.equal((await issueAdministratorRecovery(DB, recoveryHash, review[0].email)).meta.changes, 1);
    assert.equal((await issueAdministratorRecovery(DB, digest(randomBytes(32).toString("base64url")), review[0].email)).meta.changes, 0);
    const recovered = await DB.prepare("SELECT id, access_key_hash, recovery_hash FROM accounts WHERE email = ?").bind(review[0].email).first();
    assert.deepEqual(recovered, { id: "review-admin", access_key_hash: digest(review[0].accessKey), recovery_hash: recoveryHash });
    await DB.prepare("UPDATE accounts SET recovery_hash = NULL, recovery_expires = NULL WHERE id = 'review-admin'").run();
    await DB.prepare("UPDATE accounts SET recovery_hash = ?, recovery_expires = 1 WHERE id = 'review-leo'")
      .bind(digest("x".repeat(43))).run();
    await DB.prepare(`INSERT INTO sessions (token_hash, account_id, workspace, channel, expires_at)
      VALUES (?, 'review-admin', 'review', 'desktop', 1)`).bind(digest(expiredToken)).run();
    const expires = Math.floor(Date.now() / 1000) + 600;
    await DB.batch(reportSessions.map(({ account, workspace, token }) => DB.prepare(`INSERT INTO sessions
      (token_hash, account_id, workspace, channel, expires_at) VALUES (?, ?, ?, 'browser', ?)`)
      .bind(digest(token), account, workspace, expires)));
    await DB.batch(Array.from({ length: 28 }, () => DB.prepare(`INSERT INTO sessions
      (token_hash, account_id, workspace, channel, expires_at) VALUES (?, 'demo-guest', 'demo', 'browser', ?)`)
      .bind(digest(randomBytes(32).toString("hex")), expires)));
  } finally {
    await proxy.dispose();
  }

  worker = await unstable_dev("worker/index.ts", {
    config: "wrangler.jsonc", ip: "127.0.0.1", port: 0, inspectorPort: 0,
    persist: true, persistTo: directory, local: true, logLevel: "error",
    experimental: { disableExperimentalWarning: true, disableDevRegistry: true },
  });
  origin = `http://127.0.0.1:${worker.port}`;
});

after(async () => {
  try {
    await worker?.stop();
  } finally {
    if (directory && dirname(directory) === temporaryRoot && basename(directory).startsWith("rim-d1-test-")) {
      await rm(directory, { recursive: true, force: true, maxRetries: 3 });
    }
  }
});

async function request(path, expected = 200, options = {}) {
  const response = await fetch(`${origin}${path}`, options);
  assert.equal(response.status, expected, `${options.method ?? "GET"} ${path}`);
  if (path.startsWith("/api/")) assert.equal(response.headers.get("cache-control"), "no-store");
  return response;
}

function post(body, headers = { Origin: origin }) {
  return { method: "POST", headers: { "Content-Type": "application/json", ...headers }, body: JSON.stringify(body) };
}

function browserCookie(response) {
  const value = response.headers.get("set-cookie") ?? "";
  assert.ok(/^__Host-rim-session=[0-9a-f]{64};/.test(value), "an opaque session cookie was issued");
  assert.ok(/; Path=\/; Secure; HttpOnly; SameSite=Strict; Max-Age=\d+$/.test(value), "cookie flags are set");
  return { Cookie: value.split(";")[0] };
}

async function login(credentials, role, headers) {
  const response = await request("/api/auth/login", 200, post(credentials, headers));
  const data = await response.clone().json();
  assert.equal(data.session.role, role);
  assert.equal(data.session.demo, false);
  assert.ok(!Object.hasOwn(data, "token"), "browser login keeps the token out of the response body");
  return browserCookie(response);
}

async function bookings(headers) {
  const response = await request("/api/bookings", 200, { headers });
  return (await response.json()).bookings.map(record => record.id);
}

function patch(body, headers) {
  return { ...post(body, headers), method: "PATCH" };
}

test("assets and public endpoints serve the migrated D1 catalogue", async () => {
  const root = await request("/");
  const document = await root.text();
  assert.match(document, /<title>RENTinMOTION/);
  assert.match(await (await request("/desk")).text(), /<title>RENTinMOTION/);
  const asset = document.match(/src="(\/assets\/[^\"]+\.js)"/)?.[1];
  assert.ok(asset, "built React asset is linked");
  await (await request(asset)).arrayBuffer();

  const health = await (await request("/api/health")).json();
  assert.deepEqual(health, { status: "ok", database: "d1", vehicleCount: 6 });
  const { vehicles } = await (await request("/api/catalogue")).json();
  assert.equal(vehicles.length, 6);
  assert.deepEqual(vehicles.find(vehicle => vehicle.id === "C002"), {
    id: "C002", make: "Ford", model: "Ranger", kind: "car", dailyRateCents: 70000, imageKey: "ford_ranger",
  });
  await request("/api/unknown", 404);
});

test("anonymous, expired and cross-origin requests cannot acquire or use a session", async () => {
  await request("/api/bookings", 401);
  await request("/api/admin/summary", 401);
  await request("/api/auth/session", 401, { headers: { Authorization: `Bearer ${expiredToken}` } });
  await request("/api/auth/login", 403, post(review[0], { Origin: "https://example.invalid" }));
  await request("/api/auth/token", 403, post(review[0]));
  await request("/api/auth/demo", 415, { method: "POST", headers: { Origin: origin } });
  await request("/api/auth/demo", 413, post({ experience: "customer", padding: "x".repeat(2048) }));
  await request("/api/auth/login", 401, post({ ...review[0], accessKey: randomBytes(32).toString("base64url") }));
  await request("/api/auth/login", 401, post({ email: review[0].email, password: "obsolete" }));
});

test("review roles are server-assigned, with staff access and isolated customer records", async () => {
  const administrator = await login(review[0], "administrator");
  const agent = await login(review[1], "rental_agent");
  const ari = await login({ ...review[2], role: "administrator" }, "customer");
  const leo = await login(review[3], "customer");

  const { summary } = await (await request("/api/admin/summary", 200, { headers: administrator })).json();
  assert.deepEqual(summary, { vehicleCount: 6, bookingCount: 2 });
  assert.deepEqual(await bookings(agent), ["R-1001", "R-1002"]);
  assert.deepEqual(await bookings(ari), ["R-1001"]);
  assert.deepEqual(await bookings(leo), ["R-1002"]);
  await request("/api/bookings/R-1001", 200, { headers: ari });
  await request("/api/bookings/R-1002", 404, { headers: ari });
  await request("/api/bookings/D-1001", 404, { headers: administrator });
  await request("/api/admin/summary", 403, { headers: agent });
  await request("/api/admin/summary", 403, { headers: ari });
  await request("/api/auth/logout", 403, post({}, { ...ari, Origin: "https://example.invalid" }));
  await request("/api/auth/session", 200, { headers: ari });
  const logout = await request("/api/auth/logout", 200, post({}, { ...ari, Origin: origin }));
  assert.ok(logout.headers.get("set-cookie")?.includes("Max-Age=0"));
  await request("/api/auth/session", 401, { headers: ari });
  await request("/api/auth/session", 200, { headers: leo });
});

test("desktop bearer sessions share D1 data and can be revoked", async () => {
  const started = await request("/api/auth/token", 200, post(review[1], {}));
  const { token, tokenType, session } = await started.json();
  assert.ok(/^[0-9a-f]{64}$/.test(token), "an opaque bearer token was returned");
  assert.equal(tokenType, "Bearer");
  assert.equal(session.role, "rental_agent");
  assert.equal(started.headers.get("set-cookie"), null);
  const desktop = { Authorization: `Bearer ${token}` };
  assert.deepEqual(await bookings(desktop), ["R-1001", "R-1002"]);
  await request("/api/auth/session", 401, { headers: { Cookie: `__Host-rim-session=${token}` } });
  await request("/api/auth/session", 403, { headers: { ...desktop, Origin: origin } });
  await request("/api/auth/logout", 200, { method: "POST", headers: desktop });
  await request("/api/auth/session", 401, { headers: desktop });
});

test("demo sessions are read-only, expire, enforce isolation and cap concurrent sessions", async () => {
  await request("/api/auth/demo", 400, post({ experience: "administrator" }));
  const started = await request("/api/auth/demo", 200, post({ experience: "customer", role: "administrator" }));
  const { session } = await started.clone().json();
  const customer = browserCookie(started);
  assert.equal(session.role, "customer");
  assert.equal(session.demo, true);
  assert.ok(Date.parse(session.expiresAt) <= Date.now() + 15 * 60_000);
  const another = browserCookie(await request("/api/auth/demo", 200, post({ experience: "customer" })));
  await request("/api/auth/demo", 429, post({ experience: "customer" }));
  const agent = browserCookie(await request("/api/auth/demo", 200, post({ experience: "operations" })));
  assert.deepEqual(await bookings(customer), ["D-1001"]);
  const demoBookings = await bookings(agent);
  assert.ok(demoBookings.includes("D-1001") && demoBookings.includes("D-1002"));
  assert.ok(demoBookings.some(id => id.startsWith("D-A")));
  assert.ok(demoBookings.every(id => id.startsWith("D-")));
  await request("/api/bookings/D-1002", 404, { headers: customer });
  await request("/api/bookings/R-1001", 404, { headers: agent });
  await request("/api/admin/summary", 403, { headers: agent });
  await request("/api/bookings", 403, post({ ownerId: "demo-other" }, { ...agent, Origin: origin }));
  await request("/api/auth/logout", 200, post({}, { ...customer, Origin: origin }));
  await request("/api/auth/session", 401, { headers: customer });
  await request("/api/auth/session", 200, { headers: another });
  await request("/api/auth/demo", 200, post({ experience: "customer" }));
});

test("staff reporting uses scoped D1 records, stored values and observed vehicle-days", async () => {
  const [admin, agent, customer, demo] = reportHeaders;
  await request("/api/staff/insights", 401);
  await request("/api/staff/insights", 403, { headers: customer });
  await request("/api/staff/insights", 403, { headers: agent });
  await request("/api/staff/insights?days=28", 400, { headers: admin });
  const reviewReport = await (await request("/api/staff/insights", 200, { headers: admin })).json();
  assert.equal(reviewReport.demo, false);
  assert.equal(reviewReport.days.reduce((sum, day) => sum + day.occupiedDays, 0), 0);
  assert.ok(Object.values(reviewReport.queues).flatMap(queue => queue.bookings).every(booking => booking.id.startsWith("R-")));

  const report = await (await request("/api/staff/insights?days=30", 200, { headers: demo })).json();
  assert.equal(report.demo, true);
  assert.equal(report.days.length, 30);
  assert.equal(report.days[0].date, report.start);
  assert.equal(report.days.at(-1).date, report.today);
  assert.equal(report.vehicles.length, 6);
  assert.equal(report.days.reduce((sum, day) => sum + day.bookedValueCents, 0), 1_617_000);
  assert.equal(report.days.reduce((sum, day) => sum + day.returnedValueCents, 0), 1_210_000);
  assert.equal(report.days.reduce((sum, day) => sum + day.cancellations, 0), 1);
  assert.equal(report.summary.bookedValueCents, 1_617_000);
  assert.equal(report.summary.returnedValueCents, 1_210_000);
  assert.equal(report.summary.cancellations, 1);
  assert.equal(report.summary.registered, 6);
  assert.equal(report.summary.available, report.vehicles.filter(vehicle => vehicle.availability === "available").length);
  assert.equal(report.summary.utilisationPercent, Math.round(1000 * report.summary.occupiedDays / 180) / 10);
  assert.equal(report.intervals.length, 5);
  assert.deepEqual(report.intervals.map(item => item.from), [0, 7, 14, 21, 28].map(index => report.days[index].date));
  assert.deepEqual(report.intervals.map(item => item.through), [6, 13, 20, 27, 29].map(index => report.days[index].date));
  assert.equal(report.intervals.reduce((sum, item) => sum + item.bookedValueCents, 0), report.summary.bookedValueCents);
  assert.equal(report.intervals.reduce((sum, item) => sum + item.occupiedDays, 0), report.summary.occupiedDays);
  assert.deepEqual(report.intervals.map(item => item.dayCount), [7, 7, 7, 7, 2]);
  assert.deepEqual(report.previous.intervals.map(item => item.dayCount), [7, 7, 7, 7, 2]);
  const previousDate = offset => new Date(Date.parse(report.start) + offset * 86_400_000).toISOString().slice(0, 10);
  assert.equal(report.previous.through, previousDate(-1));
  assert.equal(report.previous.start, previousDate(-30));
  assert.equal(report.previous.intervals.reduce((sum, item) => sum + item.bookedValueCents, 0), report.previous.summary.bookedValueCents);
  assert.equal(Object.values(report.contracts.lengths).reduce((sum, count) => sum + count, 0), report.summary.starts);
  assert.ok(report.days.at(-1).occupiedDays >= 2);
  assert.equal(report.days.reduce((sum, day) => sum + day.occupiedDays, 0),
    report.vehicles.reduce((sum, vehicle) => sum + vehicle.occupiedDays, 0));
  assert.deepEqual(report.queues.overdue.bookings.map(item => item.id), ["D-A011"]);
  assert.ok(report.queues.pastPickup.bookings.some(item => item.id === "D-A017"));
  assert.ok(report.queues.upcoming.bookings.some(item => item.id === "D-A015"));
  const swift = report.vehicles.find(item => item.id === "C004");
  assert.equal(swift.name, "Suzuki Swift");
  assert.equal(swift.availability, "onRent");
  assert.equal(swift.utilisationPercent, Math.round(1000 * swift.occupiedDays / 30) / 10);
  const scoped = await (await request("/api/staff/insights?days=30&vehicle=C004", 200, { headers: demo })).json();
  assert.equal(scoped.summary.registered, 1);
  assert.equal(scoped.summary.bookedValueCents, swift.bookedValueCents);
  assert.equal(scoped.summary.utilisationPercent, swift.utilisationPercent);
  assert.equal(scoped.previous.summary.bookedValueCents, swift.previousBookedValueCents);
  assert.equal(scoped.vehicles.length, report.vehicles.length);
  for (const [length, count] of Object.entries(scoped.contracts.lengths)) {
    const result = await (await request(`/api/staff/bookings?status=booked&vehicle=C004&from=${scoped.start}&through=${scoped.today}&length=${length}`, 200, { headers: demo })).json();
    assert.equal(result.total, count);
  }
});

test("staff booking drill-down keeps pagination, filters and sort scoped", async () => {
  const [admin, agent, customer, demo] = reportHeaders;
  await request("/api/staff/bookings", 401);
  await request("/api/staff/bookings", 403, { headers: customer });
  await request("/api/staff/bookings?sort=untrusted", 400, { headers: admin });
  await request("/api/staff/bookings?from=2026-02-30", 400, { headers: admin });
  const reviewPage = await (await request("/api/staff/bookings?sort=value&order=desc", 200, { headers: agent })).json();
  assert.deepEqual(reviewPage.bookings.map(item => item.id), ["R-1001", "R-1002"]);
  const first = await (await request("/api/staff/bookings?sort=value&order=desc", 200, { headers: demo })).json();
  const next = await (await request("/api/staff/bookings?sort=value&order=desc&page=2", 200, { headers: demo })).json();
  assert.equal(first.bookings.length, first.pageSize);
  assert.equal(next.total, first.total);
  assert.equal(first.bookings.length + next.bookings.length, first.total);
  const ordered = [...first.bookings, ...next.bookings].map(item => item.bookedValueCents);
  assert.deepEqual(ordered, [...ordered].sort((left, right) => right - left));
  assert.ok(first.bookings.every(item => !next.bookings.some(other => other.id === item.id)));
  const due = await (await request("/api/staff/bookings?status=overdue&vehicle=C004&q=swift", 200, { headers: demo })).json();
  assert.deepEqual(due.bookings.map(item => item.id), ["D-A011"]);
  const report = await (await request("/api/staff/insights?days=7", 200, { headers: demo })).json();
  const period = `from=${report.start}&through=${report.today}`;
  const value = await (await request(`/api/staff/bookings?status=booked&${period}`, 200, { headers: demo })).json();
  assert.equal(value.bookings.reduce((sum, item) => sum + item.bookedValueCents, 0),
    report.days.reduce((sum, day) => sum + day.bookedValueCents, 0));
  const use = await (await request(`/api/staff/bookings?status=usage&vehicle=C004&${period}`, 200, { headers: demo })).json();
  assert.deepEqual(use.bookings.map(item => item.id), ["D-A011"]);
});

test("customer quote, competing reservations and staff checkout and return share one lifecycle", async () => {
  const rentalTestOrigin = { Origin: origin, "CF-Connecting-IP": "192.0.2.40" };
  const admin = await login(review[0], "administrator", rentalTestOrigin);
  const agent = await login(review[1], "rental_agent", rentalTestOrigin);
  const ari = await login(review[2], "customer", rentalTestOrigin);
  const leo = await login(review[3], "customer", rentalTestOrigin);
  const now = Date.now() + 7_200_000;
  const date = offset => new Date(now + offset * 86_400_000).toISOString().slice(0, 10);
  const vehicleId = "C005";
  const quotePath = (pickup, returnDue) => `/api/quote?${new URLSearchParams({ vehicleId, pickup, returnDue })}`;
  const writeOptions = (headers, body) => post(body, { ...headers, Origin: origin });
  const bookingAction = (id, action, headers, status = 200) => request(`/api/bookings/${id}/${action}`, status, writeOptions(headers, {}));
  const editFleet = (headers, body, status = 200) => request(`/api/staff/fleet/${vehicleId}`, status, { ...writeOptions(headers, body), method: "PATCH" });

  await request(quotePath("2027-02-29", "2027-03-02"), 400);
  await request(quotePath(date(-1), date(1)), 400);
  await request(quotePath(date(0), date(366)), 400);
  await request("/api/staff/fleet", 403, { headers: ari });
  const { quote } = await (await request(quotePath(date(0), date(1)))).json();
  assert.deepEqual(quote, { vehicleId, pickup: date(0), returnDue: date(1), days: 1, dailyRateCents: 31000, totalCents: 31000 });
  const ariPayload = { ...quote, requestId: randomUUID(), totalCents: 1, ownerId: "review-leo" };
  const leoPayload = { ...quote, requestId: randomUUID(), totalCents: 1, ownerId: "review-ari" };
  await request("/api/bookings", 403, post(ariPayload, { ...ari, Origin: "https://example.invalid" }));
  await request("/api/bookings", 403, writeOptions(agent, ariPayload));
  const competing = await Promise.all([ari, leo].map((headers, index) =>
    fetch(`${origin}/api/bookings`, writeOptions(headers, [ariPayload, leoPayload][index]))));
  assert.deepEqual(competing.map(response => response.status).sort(), [201, 409]);
  const winner = competing.findIndex(response => response.status === 201);
  const owner = [ari, leo][winner];
  const other = [leo, ari][winner];
  const payload = [ariPayload, leoPayload][winner];
  const { booking } = await competing[winner].json();
  assert.equal(booking.dailyRateCents, 31000);
  assert.equal(booking.status, "reserved");
  const replay = await request("/api/bookings", 200, writeOptions(owner, payload));
  assert.deepEqual((await replay.json()).booking, booking);
  await request("/api/bookings", 409, writeOptions(owner, { ...payload, returnDue: date(2) }));
  await request(`/api/bookings/${booking.id}`, 404, { headers: other });
  await bookingAction(booking.id, "cancel", other, 404);
  await bookingAction(booking.id, "check-out", owner, 403);
  await bookingAction(booking.id, "return", agent, 409);
  await request(quotePath(date(0), date(1)), 409);

  await editFleet(agent, { listed: true, dailyRateCents: 32050 }, 403);
  await editFleet(admin, { listed: false, dailyRateCents: 32050 }, 409);
  await editFleet(admin, { listed: true, dailyRateCents: 32050 });
  const { booking: staffView } = await (await request(`/api/bookings/${booking.id}`, 200, { headers: agent })).json();
  assert.equal(staffView.customerName, winner === 0 ? "Ari" : "Leo");
  assert.equal(staffView.dailyRateCents, 31000);

  const { quote: nextQuote } = await (await request(quotePath(date(1), date(2)))).json();
  assert.equal(nextQuote.totalCents, 32050);
  await request("/api/bookings", 409, writeOptions(owner, { ...nextQuote, dailyRateCents: 31000, requestId: randomUUID() }));
  const nextResponse = await request("/api/bookings", 201, writeOptions(owner, { ...nextQuote, requestId: randomUUID() }));
  const { booking: future } = await nextResponse.json();
  await bookingAction(future.id, "check-out", agent, 409);
  const { booking: cancelled } = await (await bookingAction(future.id, "cancel", owner)).json();
  assert.equal(cancelled.status, "cancelled");
  assert.equal((await request(quotePath(date(1), date(2)))).status, 200);

  const { booking: active } = await (await bookingAction(booking.id, "check-out", agent)).json();
  assert.equal(active.status, "active");
  assert.ok(active.checkedOutAt);
  await bookingAction(booking.id, "cancel", owner, 409);
  await editFleet(admin, { listed: false, dailyRateCents: 32050 }, 409);
  const { booking: returned } = await (await bookingAction(booking.id, "return", agent)).json();
  assert.equal(returned.status, "returned");
  assert.ok(returned.returnedAt);
  assert.deepEqual((await (await bookingAction(booking.id, "return", agent)).json()).booking, returned);
  assert.equal((await (await request(`/api/bookings/${booking.id}`, 200, { headers: owner })).json()).booking.status, "returned");

  await editFleet(admin, { listed: false, dailyRateCents: 32050 });
  assert.equal((await (await request("/api/catalogue")).json()).vehicles.some(item => item.id === vehicleId), false);
  assert.equal((await (await request(`/api/bookings/${booking.id}`, 200, { headers: owner })).json()).booking.vehicleName, "Kia Picanto");
  await request(quotePath(date(1), date(2)), 409);
  await editFleet(admin, { listed: true, dailyRateCents: 32050 });
  await request(quotePath(date(1), date(2)));
});

test("administrators manage accounts and revoke sessions without changing record ownership", async () => {
  const deviceAddress = { "CF-Connecting-IP": "192.0.2.41" };
  const browserOrigin = { ...deviceAddress, Origin: origin };
  const admin = await login(review[0], "administrator", browserOrigin);
  await request("/api/admin/accounts", 401);
  await request("/api/admin/accounts", 403, { headers: reportHeaders[1] });
  await request("/api/admin/accounts", 403, { headers: reportHeaders[2] });
  await request("/api/admin/accounts", 403, { headers: reportHeaders[3] });
  const route = "/api/admin/accounts";
  const before = await bookings(reportHeaders[2]);
  const registration = { email: "merle@rentinmotion.invalid", displayName: "Merle Daniels", role: "rental_agent" };
  const adminOrigin = { ...admin, Origin: origin };
  await request(route, 403, post(registration, { ...admin, Origin: "https://elsewhere.invalid" }));
  const { account, recoveryCode } = await (await request(route, 201, post(registration, adminOrigin))).json();
  assert.match(recoveryCode, /^[A-Za-z0-9_-]{43}$/);
  assert.equal(account.role, "rental_agent");
  assert.equal(account.provisioned, false);
  await request(route, 409, post(registration, adminOrigin));
  await request(route, 400, post({ ...registration, email: "another@rentinmotion.invalid", role: "owner" }, adminOrigin));
  const { accounts } = await (await request(`${route}?q=merle`, 200, { headers: admin })).json();
  assert.deepEqual(accounts, [account]);
  assert.equal(Object.hasOwn(accounts[0], "accessKey"), false);
  assert.equal(Object.hasOwn(accounts[0], "recoveryCode"), false);

  const password = "Meadow7?Hx";
  await request("/api/auth/recover", 400, post({ code: "x".repeat(43), password }, browserOrigin));
  await request("/api/auth/recover", 400, post({ code: recoveryCode, password: "too short" }, browserOrigin));
  await request("/api/auth/recover", 400, post({ code: recoveryCode, password: "password123" }, browserOrigin));
  await request("/api/auth/recover", 200, post({ code: recoveryCode, password }, browserOrigin));
  await request("/api/auth/recover", 400, post({ code: recoveryCode, password }, browserOrigin));
  const contact = { email: registration.email, password };
  const webSession = await login(contact, "rental_agent", browserOrigin);
  const nativeLogin = await request("/api/auth/token", 200, post(contact, deviceAddress));
  const desktop = { Authorization: `Bearer ${(await nativeLogin.json()).token}` };
  const settingsRoute = "/api/auth/settings";
  const renamed = "Merle Daniels-Smith";
  const rename = patch({ displayName: ` ${renamed} ` }, { ...webSession, Origin: origin });
  await request(settingsRoute, 401, patch({ displayName: renamed }, browserOrigin));
  await request(settingsRoute, 403, patch({ displayName: renamed }, { ...reportHeaders[3], Origin: origin }));
  await request(settingsRoute, 403, patch({ displayName: renamed }, { ...webSession, Origin: "https://elsewhere.invalid" }));
  await request(settingsRoute, 400, patch({ displayName: "   " }, { ...webSession, Origin: origin }));
  assert.deepEqual(await (await request(settingsRoute, 200, rename)).json(), { displayName: renamed });
  for (const headers of [webSession, desktop]) {
    const { session } = await (await request("/api/auth/session", 200, { headers })).json();
    assert.equal(session.displayName, renamed);
    assert.equal(session.role, "rental_agent");
  }
  const renamedAccounts = await (await request(`${route}?q=${registration.email}`, 200, { headers: admin })).json();
  assert.deepEqual(renamedAccounts.accounts, [{ ...account, displayName: renamed, provisioned: true }]);
  const detail = `${route}/${account.id}`;
  const managedName = "Merle Maseko";
  await request(detail, 403, patch({ displayName: managedName }, { ...webSession, Origin: origin }));
  await request(detail, 400, patch({ displayName: " " }, adminOrigin));
  const updated = await (await request(detail, 200, patch({ displayName: ` ${managedName} ` }, adminOrigin))).json();
  assert.deepEqual(updated.account, { ...account, displayName: managedName, provisioned: true });
  assert.equal((await (await request("/api/auth/session", 200, { headers: webSession })).json()).session.displayName, managedName);
  const { sessions } = await (await request(`${detail}/sessions`, 200, { headers: admin })).json();
  assert.deepEqual(sessions.map(item => item.channel).sort(), ["browser", "desktop"]);
  assert.ok(sessions.every(item => /^[0-9a-f]{32}$/.test(item.id)));
  const personal = await (await request("/api/auth/sessions", 200, { headers: webSession })).json();
  assert.equal(personal.sessions.filter(item => item.current).length, 1);
  await request("/api/auth/sessions", 409, post({ sessionId: personal.sessions.find(item => item.current).id }, { ...webSession, Origin: origin }));
  await request(`${detail}/sessions`, 403, post({}, { ...webSession, Origin: origin }));
  await request("/api/auth/sessions", 200, post({ sessionId: sessions.find(item => item.channel === "desktop").id }, { ...webSession, Origin: origin }));
  await request("/api/auth/session", 401, { headers: desktop });
  await request("/api/auth/session", 200, { headers: webSession });

  await request(detail, 200, patch({ enabled: false, role: "rental_agent" }, adminOrigin));
  await request("/api/auth/login", 401, post(contact, { ...browserOrigin, "CF-Connecting-IP": "192.0.2.43" }));
  await request("/api/auth/session", 401, { headers: webSession });
  await request(detail, 200, patch({ enabled: true, role: "customer" }, adminOrigin));
  const fresh = await login(contact, "customer", browserOrigin);
  await request("/api/staff/bookings", 403, { headers: fresh });
  const reset = await (await request(`${detail}/reset`, 200, post({}, adminOrigin))).json();
  assert.ok(reset.recoveryCode !== recoveryCode, "reset generates a fresh recovery code");
  await request("/api/auth/session", 200, { headers: fresh });
  const replacement = "Seaside fixture with tall dunes";
  const laterOrigin = { Origin: origin, "CF-Connecting-IP": "192.0.2.42" };
  await request("/api/auth/recover", 200, post({ code: reset.recoveryCode, password: replacement }, laterOrigin));
  await request("/api/auth/session", 401, { headers: fresh });
  await request("/api/auth/login", 401, post(contact, laterOrigin));
  const afterReset = await login({ ...contact, password: replacement }, "customer", laterOrigin);
  const userOrigin = { ...afterReset, ...laterOrigin };
  assert.deepEqual(await (await request(settingsRoute, 200, { headers: afterReset })).json(), {
    email: contact.email, hasPassword: true, displayName: managedName,
  });
  const newEmail = "merle.updated@rentinmotion.invalid";
  const finalPassword = "Mint?5Skye";
  await request(settingsRoute, 400, post({ email: newEmail, currentCredential: replacement, newPassword: "Mint?5Sky" }, userOrigin));
  await request(settingsRoute, 403, post({ email: newEmail, currentCredential: password, newPassword: finalPassword }, userOrigin));
  await request(settingsRoute, 200, post({ email: newEmail, currentCredential: replacement, newPassword: finalPassword }, userOrigin));
  await request("/api/auth/session", 401, { headers: afterReset });
  const saved = await login({ email: newEmail, password: finalPassword }, "customer", laterOrigin);
  const revoked = await (await request(`${detail}/sessions`, 200, post({}, adminOrigin))).json();
  assert.equal(revoked.revoked, 1);
  await request("/api/auth/session", 401, { headers: saved });
  for (let attempt = 0; attempt < 10; attempt++) {
    await request("/api/auth/login", 401, post({ email: newEmail, password: "incorrect fixture password" },
      { Origin: origin, "CF-Connecting-IP": `192.0.2.${100 + attempt}` }));
  }
  await request("/api/auth/login", 429, post({ email: newEmail, password: finalPassword },
    { Origin: origin, "CF-Connecting-IP": "192.0.2.110" }));
  await request(`${route}/review-admin`, 409, patch({ enabled: false, role: "administrator" }, adminOrigin));
  const remove = headers => ({ method: "DELETE", headers });
  await request(`${route}/review-admin`, 409, remove(adminOrigin));
  await request(`${route}/review-ari`, 409, remove(adminOrigin));
  assert.deepEqual(await bookings(reportHeaders[2]), before);
  const disposable = { email: "lerato.4@rentinmotion.invalid", displayName: "Lerato Mokoena", role: "rental_agent" };
  const created = await (await request(route, 201, post(disposable, adminOrigin))).json();
  const disposableRoute = `${route}/${created.account.id}`;
  const disposalOrigin = { Origin: origin, "CF-Connecting-IP": "192.0.2.48" };
  await request("/api/auth/recover", 200, post({ code: created.recoveryCode, password }, disposalOrigin));
  const active = await login({ email: disposable.email, password }, "rental_agent", disposalOrigin);
  const pendingReset = await (await request(`${disposableRoute}/reset`, 200, post({}, adminOrigin))).json();
  await request(disposableRoute, 403, remove({ ...active, Origin: origin }));
  await request(disposableRoute, 403, remove({ ...admin, Origin: "https://elsewhere.invalid" }));
  assert.deepEqual(await (await request(disposableRoute, 200, remove(adminOrigin))).json(), { deleted: true });
  await request(disposableRoute, 404, remove(adminOrigin));
  await request("/api/auth/session", 401, { headers: active });
  await request("/api/auth/recover", 400, post({ code: pendingReset.recoveryCode, password }, disposalOrigin));
  const remaining = await (await request(`${route}?q=${disposable.email}`, 200, { headers: admin })).json();
  assert.deepEqual(remaining.accounts, []);
  await request("/api/auth/logout", 200, post({}, adminOrigin));
});

test("D1 rejects overlapping reservations at write time and accepts adjacent dates", async () => {
  await worker.stop();
  worker = undefined;
  const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", persist: { path: join(directory, "v3") }, remoteBindings: false });
  const { DB } = proxy.env;
  const insert = (id, pickup, due, status = "reserved", owner = "review-ari") => DB.prepare(`INSERT INTO bookings
    (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents)
    VALUES (?, 'review', ?, 'C002', ?, ?, ?, 70000)`).bind(id, owner, pickup, due, status).run();
  try {
    const attempts = await Promise.allSettled([
      insert("T-1", "2027-01-14", "2027-01-17"), insert("T-2", "2027-01-14", "2027-01-17"),
    ]);
    assert.equal(attempts.filter(result => result.status === "fulfilled").length, 1);
    const rejected = attempts.find(result => result.status === "rejected");
    assert.match(String(rejected?.reason), /booking_overlap/);
    await insert("T-3", "2027-01-15", "2027-01-17", "cancelled");
    await assert.rejects(DB.prepare("UPDATE bookings SET status = 'reserved' WHERE id = 'T-3'").run(), /booking_overlap/);
    await assert.rejects(insert("T-4", "2027-01-18", "2027-01-20", "reserved", "demo-guest"), /FOREIGN KEY/);
    await insert("T-5", "2030-01-01", "2030-01-03", "active");
    await assert.rejects(insert("T-6", "2030-01-03", "2030-01-05", "active"), /UNIQUE constraint failed/);
    await assert.rejects(DB.prepare("UPDATE accounts SET enabled = 0 WHERE id = 'review-admin'").run(), /last_administrator/);
    const stored = await DB.prepare("SELECT password_verifier, access_key_hash, recovery_hash FROM accounts WHERE email = ?")
      .bind("merle.updated@rentinmotion.invalid").first();
    assert.match(stored.password_verifier, /^scrypt-v1:[0-9a-f]{32}:[0-9a-f]{64}$/);
    assert.equal(stored.access_key_hash, null);
    assert.equal(stored.recovery_hash, null);
    assert.equal(await DB.prepare("SELECT COUNT(*) AS count FROM bookings WHERE id IN ('T-1', 'T-2')").first("count"), 1);
    assert.equal(await DB.prepare("SELECT COUNT(*) AS count FROM sessions WHERE expires_at = 1").first("count"), 0);
  } finally {
    await proxy.dispose();
  }
});
