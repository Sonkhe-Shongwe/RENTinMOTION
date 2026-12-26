import assert from "node:assert/strict";
import { execFile, execFileSync } from "node:child_process";
import { mkdtemp, realpath, rm } from "node:fs/promises";
import { randomUUID } from "node:crypto";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";
import { promisify } from "node:util";
import { getPlatformProxy, unstable_dev } from "wrangler";
import { generateReviewAccounts, provisionReviewAccounts } from "./accounts.mjs";

const application = process.argv[2];
assert.ok(application, "Pass the Windows Qt application executable.");
process.env.WRANGLER_SEND_METRICS = "false";
const run = promisify(execFile);
const base = await realpath(tmpdir());
const directory = await mkdtemp(join(base, "rim-connected-native-"));
let worker;
try {
  execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "migrations", "apply", "DB",
    "--local", "--persist-to", directory], { env: { ...process.env, CI: "true" } });
  const accounts = generateReviewAccounts();
  const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", persist: { path: join(directory, "v3") }, remoteBindings: false });
  try {
    await provisionReviewAccounts(proxy.env.DB, accounts);
    // Reuse the shipped synthetic reporting samples in this disposable review database.
    await proxy.env.DB.prepare(`INSERT INTO bookings
      (id, workspace, owner_id, vehicle_id, pickup, return_due, status, daily_rate_cents, checked_out_at, returned_at)
      SELECT 'R-' || id, 'review', (SELECT id FROM accounts WHERE email = ? AND workspace = 'review'),
        vehicle_id, pickup, return_due, status, daily_rate_cents, checked_out_at, returned_at
      FROM bookings WHERE workspace = 'demo' AND id GLOB 'D-A*'`).bind(accounts[2].email).run();
  } finally {
    await proxy.dispose();
  }
  worker = await unstable_dev("worker/index.ts", {
    config: "wrangler.jsonc", ip: "127.0.0.1", port: 0, inspectorPort: 0, persist: true, persistTo: directory,
    local: true, logLevel: "error", experimental: { disableExperimentalWarning: true, disableDevRegistry: true },
  });
  const origin = `http://127.0.0.1:${worker.port}`;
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
  const adminPassword = randomUUID() + " administrator";
  const adminDisplayName = "Nandi Maseko";
  const agentSignIn = await request("/api/auth/login", 200, post(agent));
  const agentCookie = agentSignIn.headers.getSetCookie()[0].split(";")[0];
  await request("/api/auth/settings", 200, post({
    email: agent.email, currentCredential: agent.accessKey, newPassword: agentPassword,
  }, agentCookie));
  const signedIn = await request("/api/auth/login", 200, post(customer));
  const cookie = signedIn.headers.getSetCookie()[0].split(";")[0];
  const date = offset => new Date(Date.now() + 7_200_000 + offset * 86_400_000).toISOString().slice(0, 10);
  const query = new URLSearchParams({ vehicleId: "C005", pickup: date(0), returnDue: date(1) });
  const { quote } = await (await request(`/api/quote?${query}`, 200)).json();
  const { booking } = await (await request("/api/bookings", 201, post({ ...quote, requestId: randomUUID() }, cookie))).json();
  assert.equal(booking.status, "reserved");
  try {
    const result = await run(resolve(application), ["--connected-smoke"], { timeout: 90_000, windowsHide: !process.argv[3], env: {
      ...process.env, RIM_CONNECTED_ORIGIN: origin, RIM_SMOKE_EMAIL: admin.email,
      RIM_SMOKE_ACCESS_KEY: admin.accessKey, RIM_SMOKE_BOOKING_ID: booking.id,
      RIM_SMOKE_AGENT_EMAIL: agent.email, RIM_SMOKE_AGENT_PASSWORD: agentPassword, RIM_SMOKE_ADMIN_PASSWORD: adminPassword,
      RIM_SMOKE_DISPLAY_NAME: adminDisplayName,
      RIM_SMOKE_CAPTURE: process.argv[3] ? resolve(process.argv[3]) : "",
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
  await request("/api/auth/logout", 200, post({}, adminCookie));
  await request("/api/auth/logout", 200, post({}, cookie));
  process.stdout.write("PASS: shared rental operations, Windows display-name editing, password enrollment, and cross-client sign-in.\n");
} finally {
  try {
    await worker?.stop();
  } finally {
    if (dirname(directory) === base && basename(directory).startsWith("rim-connected-native-")) {
      await rm(directory, { recursive: true, force: true, maxRetries: 3 });
    }
  }
}
