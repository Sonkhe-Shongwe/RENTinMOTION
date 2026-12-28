import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { randomUUID } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";

assert.equal(process.argv[2], "--disposable", "This test creates and removes a new synthetic D1 database.");
const web = fileURLToPath(new URL("../", import.meta.url));
const name = "rim-qa-recovery-" + randomUUID().slice(0, 12);
const output = resolve(web, "../build/release-closure", name);
mkdirSync(output, { recursive: true });
const report = { name, started: new Date().toISOString(), checks: [] };
function wrangler(...args) {
  return execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", ...args], {
    cwd: web, encoding: "utf8", timeout: 150_000,
    env: { ...process.env, CI: "true", WRANGLER_SEND_METRICS: "false", WRANGLER_LOG_PATH: output },
  });
}
const list = () => JSON.parse(wrangler("list", "--json"));
let database;
try {
  const before = list();
  assert.ok(before.length < 10, "The account needs room under the D1 Free database limit.");
  assert.ok(!before.some(item => item.name === name));
  wrangler("create", name);
  const [created, ...duplicates] = list().filter(item => item.name === name);
  assert.ok(created && !duplicates.length && created.version === "production");
  assert.match(created.uuid, /^[0-9a-f-]{36}$/);
  database = created;
  assert.ok(!before.some(item => item.uuid === database.uuid));
  const config = resolve(output, "fixture.json");
  writeFileSync(config, JSON.stringify({ name, d1_databases: [{
    binding: "QA", database_name: name, database_id: database.uuid,
    migrations_dir: resolve(web, "migrations"),
  }] }));
  const execute = sql => JSON.parse(wrangler("execute", "QA", "--remote", "--config", config, "--command", sql, "--json"));
  const reservation = () => execute("SELECT status, daily_rate_cents, vehicle_id FROM bookings WHERE id='R-1001'")[0].results;
  wrangler("migrations", "apply", "QA", "--remote", "--config", config);
  const expected = [{ status: "reserved", daily_rate_cents: 70000, vehicle_id: "C002" }];
  assert.deepEqual(reservation(), expected);
  report.checks.push("Candidate migrations and synthetic reservation verified");

  const { bookmark } = JSON.parse(wrangler("time-travel", "info", "QA", "--config", config, "--json"));
  assert.match(bookmark, /^[0-9a-f-]+$/);
  execute("UPDATE bookings SET status='cancelled' WHERE id='R-1001'");
  assert.deepEqual(reservation(), [{ ...expected[0], status: "cancelled" }]);
  report.checks.push("Later cancellation committed to the disposable hosted database");
  JSON.parse(wrangler("time-travel", "restore", "QA", "--config", config, "--bookmark", bookmark, "--json"));
  assert.deepEqual(reservation(), expected);
  assert.deepEqual(execute("PRAGMA foreign_key_check")[0].results, []);
  assert.equal(execute("SELECT count(*) AS total FROM d1_migrations")[0].results[0].total, 8);
  report.checks.push("Cloudflare restored reserved state, rate, vehicle, intact foreign keys and all eight migrations");
  report.status = "passed";
} catch (error) {
  report.status = "failed";
  report.error = error.message.split("\n")[0];
  process.exitCode = 1;
} finally {
  try {
    if (database) {
      const found = list().find(item => item.uuid === database.uuid);
      assert.equal(found?.name, name, "Cleanup requires the exact database created in this run.");
      wrangler("delete", name, "--skip-confirmation");
      assert.ok(!list().some(item => item.uuid === database.uuid));
      report.cleanedUp = true;
    }
  } catch {
    report.cleanedUp = false;
    process.exitCode = 1;
  } finally {
    report.finished = new Date().toISOString();
    writeFileSync(resolve(output, "report.json"), JSON.stringify(report, null, 2) + "\n");
    console.log(JSON.stringify(report, null, 2));
  }
}
