import { randomBytes } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
import Scrypt from "scrypt-kdf";
import { getPlatformProxy } from "wrangler";

const reviewEmails = [
  "admin@rentinmotion.invalid",
  "agent@rentinmotion.invalid",
  "ari@rentinmotion.invalid",
  "leo@rentinmotion.invalid",
];

export function generateReviewAccounts() {
  return reviewEmails.map(email => ({ email, password: randomBytes(24).toString("base64url") }));
}

export async function provisionReviewAccounts(db, accounts) {
  const updates = [];
  for (const { email, password } of accounts) {
    // OWASP scrypt profile N=2^15, r=8, p=3. Use the same cost in emulation and preview.
    const key = await Scrypt.kdf(password, { logN: 15, r: 8, p: 3 });
    updates.push(db.prepare("UPDATE accounts SET password_hash = ? WHERE workspace = 'review' AND email = ?")
      .bind(Buffer.from(key).toString("base64"), email));
  }
  const results = await db.batch(updates);
  if (results.some(result => result.meta.changes !== 1)) throw new Error("Review accounts are missing their seed rows.");
}

async function provisionLocal() {
  const file = new URL("../.local-accounts.json", import.meta.url);
  let accounts;
  try {
    accounts = JSON.parse(await readFile(file, "utf8"));
  } catch (error) {
    if (error.code !== "ENOENT") throw error;
    accounts = generateReviewAccounts();
    await writeFile(file, `${JSON.stringify(accounts, null, 2)}\n`, { flag: "wx", mode: 0o600 });
  }
  if (!Array.isArray(accounts) || accounts.length !== reviewEmails.length || accounts.some((account, index) =>
    account.email !== reviewEmails[index] || !/^[A-Za-z0-9_-]{32}$/.test(account.password))) {
    throw new Error("The local fixture credential file is invalid.");
  }

  const proxy = await getPlatformProxy({ configPath: "wrangler.jsonc", remoteBindings: false });
  try {
    await provisionReviewAccounts(proxy.env.DB, accounts);
    console.log("Local synthetic review accounts are ready. Read credentials from web/.local-accounts.json.");
  } finally {
    await proxy.dispose();
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) await provisionLocal();
