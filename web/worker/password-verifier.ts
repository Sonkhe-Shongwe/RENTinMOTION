import { DurableObject } from "cloudflare:workers";
import { Buffer } from "node:buffer";
import { randomBytes, scryptSync, timingSafeEqual } from "node:crypto";

const settings = { N: 32768, r: 8, p: 3, maxmem: 48 * 1024 * 1024 };
const format = /^scrypt-v1:([0-9a-f]{32}):([0-9a-f]{64})$/;
// Non-secret fixed input used to give unknown accounts the same KDF work.
const dummySalt = Buffer.alloc(16);
const dummyHash = Buffer.alloc(32);

export class PasswordVerifier extends DurableObject {
  checkLogin(password: string, verifier: string | null, account: string): boolean | null {
    const sql = this.ctx.storage.sql;
    sql.exec(`CREATE TABLE IF NOT EXISTS password_attempts (
      account TEXT PRIMARY KEY, failures INTEGER NOT NULL, expires_at INTEGER NOT NULL
    )`);
    const now = Date.now();
    const state = sql.exec<{ failures: number; expires_at: number }>(
      "SELECT failures, expires_at FROM password_attempts WHERE account = ?", account).toArray()[0];
    if (state && state.expires_at > now && state.failures >= 10) return null;

    if (this.check(password, verifier)) {
      sql.exec("DELETE FROM password_attempts WHERE account = ?", account);
      return true;
    }
    if (state && state.expires_at > now) {
      sql.exec("UPDATE password_attempts SET failures = failures + 1 WHERE account = ?", account);
    } else {
      sql.exec(`INSERT INTO password_attempts (account, failures, expires_at) VALUES (?, 1, ?)
        ON CONFLICT(account) DO UPDATE SET failures = 1, expires_at = excluded.expires_at`, account, now + 60_000);
    }
    return false;
  }

  derive(password: string): string {
    const salt = randomBytes(16);
    return `scrypt-v1:${salt.toString("hex")}:${scryptSync(password, salt, 32, settings).toString("hex")}`;
  }

  check(password: string, verifier: string | null): boolean {
    const match = verifier?.match(format);
    const salt = match ? Buffer.from(match[1], "hex") : dummySalt;
    const saved = match ? Buffer.from(match[2], "hex") : dummyHash;
    const equal = timingSafeEqual(scryptSync(password, salt, 32, settings), saved);
    return !!match && equal;
  }
}
