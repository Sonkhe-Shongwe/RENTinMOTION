import { execFileSync } from "node:child_process";
import { mkdtemp, realpath, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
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
    async function start() {
      worker = await unstable_dev("worker/index.ts", {
        config: "wrangler.jsonc", envFiles: [isolatedEnv], ip: "127.0.0.1", port: 0, inspectorPort: 0, persist: true, persistTo: directory,
        local: true, logLevel: "error", experimental: { disableExperimentalWarning: true, disableDevRegistry: true },
      });
      return "http://127.0.0.1:" + worker.port;
    }
    const origin = await start();
    return await use({ origin, accounts, restart: async () => {
      await worker.stop();
      worker = undefined;
      return start();
    } });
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
