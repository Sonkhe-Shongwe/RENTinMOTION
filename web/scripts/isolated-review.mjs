import { execFileSync } from "node:child_process";
import { mkdir, mkdtemp, readdir, realpath, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join, relative } from "node:path";
import { DatabaseSync, backup } from "node:sqlite";
import { getPlatformProxy, unstable_dev } from "wrangler";
import { generateReviewAccounts, provisionReviewAccounts } from "./accounts.mjs";

// The directory and port are always allocated here. Callers cannot pass an owner
// profile, database, Worker configuration, or existing server.
export async function withIsolatedReview(use, { seed } = {}) {
  process.env.WRANGLER_SEND_METRICS = "false";
  const base = await realpath(tmpdir());
  const directory = await mkdtemp(join(base, "rim-acceptance-d1-"));
  let worker;
  try {
    const isolatedEnv = join(directory, "fixture.env");
    await writeFile(isolatedEnv, "");
    execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "migrations", "apply", "DB",
      "--local", "--persist-to", directory], { env: { ...process.env, CI: "true" }, timeout: 60_000 });
    const accounts = generateReviewAccounts();
    const proxy = await getPlatformProxy({
      configPath: "wrangler.jsonc", envFiles: [isolatedEnv], persist: { path: join(directory, "v3") }, remoteBindings: false,
    });
    try {
      await provisionReviewAccounts(proxy.env.DB, accounts);
      await seed?.(proxy.env.DB, accounts);
    } finally {
      await proxy.dispose();
    }
    async function start(persistTo = directory) {
      worker = await unstable_dev("worker/index.ts", {
        config: "wrangler.jsonc", envFiles: [isolatedEnv], ip: "127.0.0.1", port: 0, inspectorPort: 0, persist: true, persistTo,
        local: true, logLevel: "error", experimental: { disableExperimentalWarning: true, disableDevRegistry: true },
      });
      return "http://127.0.0.1:" + worker.port;
    }
    async function stop() {
      await worker.stop();
      worker = undefined;
    }

    // Snapshot the local D1 SQLite file after closing workerd. Reopen the
    // original so the test can prove the restored snapshot is independent.
    const restoredStore = join(directory, "restored");
    async function snapshotD1() {
      await stop();
      const d1Directory = join(directory, "v3", "d1");
      const entries = await readdir(d1Directory, { withFileTypes: true, recursive: true });
      const databases = entries.filter(entry => entry.isFile() && entry.name.endsWith(".sqlite"));
      let rentalDatabases = 0;
      for (const entry of databases) {
        const source = join(entry.parentPath, entry.name);
        const restored = join(restoredStore, relative(directory, source));
        await mkdir(dirname(restored), { recursive: true });
        const db = new DatabaseSync(source, { readOnly: true });
        try {
          await backup(db, restored);
        } finally {
          db.close();
        }
        const copy = new DatabaseSync(restored, { readOnly: true });
        try {
          if (copy.prepare("PRAGMA integrity_check").get()?.integrity_check !== "ok"
              || copy.prepare("PRAGMA foreign_key_check").all().length) {
            throw new Error("The restored D1 file failed SQLite integrity checks.");
          }
          const schema = copy.prepare("SELECT count(*) AS total FROM sqlite_schema WHERE type = 'table' AND name IN ('accounts', 'bookings')").get();
          if (schema.total === 2) rentalDatabases++;
        } finally {
          copy.close();
        }
      }
      if (rentalDatabases !== 1) throw new Error("Expected exactly one disposable rental schema in the D1 snapshot.");
      return start();
    }

    const origin = await start();
    return await use({
      origin, accounts, snapshotD1,
      restart: async () => { await stop(); return start(); },
      openRestoredD1: async () => { await stop(); return start(restoredStore); },
    });
  } finally {
    try {
      await worker?.stop();
    } finally {
      if (dirname(directory) === base && basename(directory).startsWith("rim-acceptance-d1-")) {
        await rm(directory, { recursive: true, force: true, maxRetries: 3 });
      }
    }
  }
}

export function southAfricanDay(offset = 0) {
  return new Date(Date.now() + 7_200_000 + offset * 86_400_000).toISOString().slice(0, 10);
}
