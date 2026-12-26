import { execFileSync } from "node:child_process";
import { createHash, randomBytes } from "node:crypto";
import { resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { getPlatformProxy } from "wrangler";

const initialEmail = "admin@rentinmotion.invalid";
const seedAdministrator = `UPDATE accounts SET recovery_hash = ?, recovery_expires = unixepoch() + 1800
  WHERE workspace = 'review' AND email = '${initialEmail}' AND role = 'administrator' AND enabled = 1
    AND NOT EXISTS (SELECT 1 FROM accounts WHERE workspace = 'review' AND role = 'administrator'
      AND enabled = 1 AND (access_key_hash IS NOT NULL OR password_verifier IS NOT NULL
        OR (recovery_hash IS NOT NULL AND recovery_expires > unixepoch())))`;

export function bootstrapAdministrator(db, recoveryHash) {
  return db.prepare(seedAdministrator).bind(recoveryHash).run();
}

function bootstrapRemote(config, hash) {
  // Only the digest is sent to Wrangler. The setup code stays in this process.
  const sql = seedAdministrator.replace("?", `'${hash}'`);
  const data = execFileSync(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "d1", "execute", "DB",
    "--remote", "--config", config, "--command", sql, "--json"], {
    encoding: "utf8", env: { ...process.env, WRANGLER_SEND_METRICS: "false" },
    stdio: ["ignore", "pipe", "ignore"],
  });
  return JSON.parse(data)[0];
}

async function main() {
  const args = process.argv.slice(2);
  const remote = args.length === 5 && args[0] === "--remote" && args[1] === "--config" && args[3] === "--origin";
  const ownerReview = args.length === 1 && args[0] === "--owner-review";
  if (!process.stdout.isTTY || (!remote && !ownerReview && args.join(" ") !== "--local")) {
    throw new Error("Use --local, --owner-review, or --remote --config <authorised-config> --origin <https-origin>.");
  }
  const origin = remote ? new URL(args[4]) : new URL(`http://127.0.0.1:${ownerReview ? 8788 : 8787}`);
  if (remote && (origin.protocol !== "https:" || origin.href !== `${origin.origin}/`)) {
    throw new Error("Use the authorised HTTPS service origin.");
  }
  const config = remote ? resolve(args[2]) : undefined;
  process.chdir(fileURLToPath(new URL("../", import.meta.url)));
  const code = randomBytes(32).toString("base64url");
  const hash = createHash("sha256").update(code).digest("hex");
  let result;
  if (remote) {
    result = bootstrapRemote(config, hash);
  } else {
    const proxy = await getPlatformProxy({
      configPath: "wrangler.jsonc", remoteBindings: false,
      ...(ownerReview ? { persist: { path: resolve("../build/owner-acceptance/d1/v3") } } : {}),
    });
    try { result = await bootstrapAdministrator(proxy.env.DB, hash); }
    finally { await proxy.dispose(); }
  }
  if (result?.meta?.changes !== 1) {
    throw new Error("No account changed. An administrator or unexpired setup link already exists, or the initial account is unavailable.");
  }
  console.log(`Share this one-time setup link privately with the administrator. It expires in 30 minutes.\nEmail: ${initialEmail}\n${new URL(`/password#code=${code}`, origin)}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  await main().catch(() => {
    console.error("Administrator setup did not complete. Check the target database, applied migrations, existing administrator and interactive terminal.");
    process.exitCode = 1;
  });
}
