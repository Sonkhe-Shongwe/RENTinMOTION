import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash, randomBytes } from "node:crypto";
import { mkdtemp, realpath, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { after, before, test } from "node:test";
import { getPlatformProxy, unstable_dev } from "wrangler";
import { generateReviewAccounts, provisionReviewAccounts } from "../scripts/accounts.mjs";

let directory;
let temporaryRoot;
let worker;
let origin;
const review = generateReviewAccounts();
const expiredToken = randomBytes(32).toString("hex");
const digest = token => createHash("sha256").update(token).digest("hex");

before(async () => {
  process.env.WRANGLER_SEND_METRICS = "false";
  temporaryRoot = await realpath(tmpdir());
  directory = await mkdtemp(join(temporaryRoot, "rim-d1-test-"));
  execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "migrations", "apply", "DB",
    "--local", "--persist-to", directory], { env: { ...process.env, CI: "true" } });

  const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", persist: { path: join(directory, "v3") }, remoteBindings: false });
  try {
    const { DB } = proxy.env;
    await provisionReviewAccounts(DB, review);
    await DB.prepare(`INSERT INTO sessions (token_hash, account_id, workspace, channel, expires_at)
      VALUES (?, 'review-admin', 'review', 'desktop', 1)`).bind(digest(expiredToken)).run();
    const expires = Math.floor(Date.now() / 1000) + 600;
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

async function login(credentials, role) {
  const response = await request("/api/auth/login", 200, post(credentials));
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

test("assets and public endpoints serve the migrated D1 catalogue", async () => {
  const root = await request("/");
  const document = await root.text();
  assert.match(document, /<title>RENTinMOTION/);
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
  await request("/api/auth/login", 400, post({ email: review[0].email, password: "obsolete" }));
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
  assert.deepEqual(await bookings(agent), ["D-1001", "D-1002"]);
  await request("/api/bookings/D-1002", 404, { headers: customer });
  await request("/api/bookings/R-1001", 404, { headers: agent });
  await request("/api/admin/summary", 403, { headers: agent });
  await request("/api/bookings", 404, post({ ownerId: "demo-other" }, { ...agent, Origin: origin }));
  await request("/api/auth/logout", 200, post({}, { ...customer, Origin: origin }));
  await request("/api/auth/session", 401, { headers: customer });
  await request("/api/auth/session", 200, { headers: another });
  await request("/api/auth/demo", 200, post({ experience: "customer" }));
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
    assert.equal(await DB.prepare("SELECT COUNT(*) AS count FROM bookings WHERE id IN ('T-1', 'T-2')").first("count"), 1);
    assert.equal(await DB.prepare("SELECT COUNT(*) AS count FROM sessions WHERE expires_at = 1").first("count"), 0);
  } finally {
    await proxy.dispose();
  }
});
