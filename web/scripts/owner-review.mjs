import { execFileSync } from "node:child_process";
import { mkdir } from "node:fs/promises";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { getPlatformProxy, unstable_dev } from "wrangler";

const web = fileURLToPath(new URL("../", import.meta.url));
process.chdir(web);
const database = resolve(web, "../build/owner-acceptance/d1");
const port = 8788;
const origin = `http://127.0.0.1:${port}`;
const accounts = [
  { role: "administrator", name: "Nomsa Jacobs", email: "admin@rentinmotion.invalid" },
  { role: "rental_agent", name: "Sipho Naidoo", email: "agent@rentinmotion.invalid" },
  { role: "customer", name: "Ari Mokoena", email: "ari@rentinmotion.invalid" },
  { role: "customer", name: "Leo Maseko", email: "leo@rentinmotion.invalid" },
];

async function seedReviewHistory(db) {
  const once = "NOT EXISTS (SELECT 1 FROM owner_review_seed WHERE id = 1)";
  const southAfricanDate = new Date(Date.now() + 2 * 60 * 60 * 1_000).toISOString().slice(0, 10);
  const schedule = [
    ["C005", -88, 3, "returned"], ["C002", -84, 5, "returned"], ["C008", -80, 4, "returned"],
    ["M001", -75, 2, "returned"], ["C004", -71, 3, "returned"], ["M002", -67, 5, "returned"],
    ["C002", -63, 6, "returned"], ["C008", -58, 3, "returned"], ["C005", -54, 2, "returned"],
    ["C004", -50, 7, "cancelled"], ["M001", -45, 3, "returned"], ["C008", -41, 5, "returned"],
    ["C002", -37, 6, "returned"], ["C004", -33, 4, "returned"], ["C005", -29, 5, "returned"],
    ["M002", -25, 3, "returned"], ["C008", -21, 4, "returned"], ["C004", -18, 3, "returned"],
    ["C002", -16, 4, "returned"], ["M001", -13, 3, "cancelled"], ["C005", -11, 4, "returned"],
    ["M002", -9, 3, "returned"], ["C004", -7, 2, "returned"], ["C008", -6, 4, "returned"],
    ["C005", -3, 2, "returned"], ["C002", -5, 3, "active"], ["M001", -2, 2, "active"],
    ["C004", 0, 2, "reserved"], ["M002", 2, 3, "reserved"], ["C005", 4, 3, "reserved"],
    ["C008", -3, 2, "reserved"],
  ];
  const statements = schedule.map(([vehicle, offset, days, status], index) => {
    const day = offset => `${offset} days`;
    // Historic returns include early, on-time and late handovers. Keep the
    // agreed due date and stored rate separate from the actual return.
    const actual = offset + days + (index % 4 === 0 ? 1 : index % 4 === 1 ? -1 : 0);
    const owner = index % 2 === 0 ? "review-ari" : "review-leo";
    const id = `R-JHB-${2401 + index}`;
    return db.prepare(`WITH anchor(day) AS (VALUES (?)), dates AS (
      SELECT date(day, ?) AS pickup, date(day, ?) AS due, date(day, ?) AS actual FROM anchor)
      INSERT INTO bookings (id, workspace, owner_id, vehicle_id, pickup, return_due,
        status, daily_rate_cents, checked_out_at, returned_at)
      SELECT ?, 'review', ?, vehicles.id, pickup, due, ?,
        vehicles.daily_rate_cents - ?,
        CASE WHEN ? IN ('active', 'returned') THEN pickup || 'T07:30:00Z' END,
        CASE WHEN ? = 'returned' THEN actual || 'T13:30:00Z' END
      FROM vehicles CROSS JOIN dates WHERE vehicles.id = ? AND ${once}`)
      .bind(southAfricanDate, day(offset), day(offset + days), day(actual), id, owner, status,
        status === "returned" ? (index % 3) * 2_500 : 0, status, status, vehicle);
  });
  await db.batch([
    db.prepare("CREATE TABLE IF NOT EXISTS owner_review_seed (id INTEGER PRIMARY KEY CHECK (id = 1))"),
    ...accounts.map(({ email, name }) => db.prepare(`UPDATE accounts SET display_name = ? WHERE email = ? AND ${once}`).bind(name, email)),
    ...statements,
    db.prepare("INSERT INTO owner_review_seed (id) VALUES (1) ON CONFLICT (id) DO NOTHING"),
  ]);
}

process.env.WRANGLER_SEND_METRICS = "false";
const runningService = await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(1_000) }).catch(() => undefined);
if (runningService) throw new Error(`The local review address is already in use. Open ${origin} in your browser.`);
await mkdir(database, { recursive: true });
execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "migrations", "apply", "DB", "--local", "--persist-to", database], {
  stdio: "inherit", env: { ...process.env, CI: "true" },
});
const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", remoteBindings: false, persist: { path: join(database, "v3") } });
try {
  await seedReviewHistory(proxy.env.DB);
  const activeAdmin = await proxy.env.DB.prepare(`SELECT 1 FROM accounts WHERE workspace = 'review'
    AND role = 'administrator' AND enabled = 1 AND (access_key_hash IS NOT NULL OR password_verifier IS NOT NULL
      OR (recovery_hash IS NOT NULL AND recovery_expires > unixepoch())) LIMIT 1`).first();
  if (!activeAdmin) console.log("Initial account setup: node scripts/bootstrap-admin.mjs --owner-review");
} finally { await proxy.dispose(); }

const worker = await unstable_dev("worker/index.ts", {
  config: "wrangler.jsonc", ip: "127.0.0.1", port, inspectorPort: 0, persist: true, persistTo: database,
  local: true, logLevel: "error", experimental: { disableExperimentalWarning: true, disableDevRegistry: true },
});
try {
  console.log(`Owner review ready at ${origin}.`);
  await new Promise(done => {
    process.once("SIGINT", done);
    process.once("SIGTERM", done);
  });
} finally { await worker.stop(); }
