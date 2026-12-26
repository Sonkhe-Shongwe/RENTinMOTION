import { Buffer } from "node:buffer";
import { timingSafeEqual } from "node:crypto";
import { allowChannel, digest, rateLimit, requireSession, requireWriteSession } from "./auth";
import type { Env } from "./auth";
import { HttpError, json, readObject } from "./http";

const legacyPattern = /^[A-Za-z0-9_-]{43}$/;
const common = new Set([
  "123456789012345", "1234567890123456", "12345678901234567890", "123456789123456",
  "passwordpassword", "password1234567", "qwertyuiop12345", "qwertyuiopasdfgh",
  "qwertyuiopasdfghjkl", "abcdefghijklmnopqrstuvwxyz", "iloveyouiloveyou",
  "letmeinletmeinletmein", "correcthorsebatterystaple", "rentinmotion123",
  "rentinmotionpassword", "rentinmotionadministrator",
]);

export function passwordService(env: Env, key: string) {
  if (!env.PASSWORDS) throw new HttpError(503, "password_unavailable", "Password sign-in is unavailable on this service.");
  return env.PASSWORDS.getByName("verifier-" + (parseInt(digest(key)[0], 16) % 4));
}

function normalized(value: unknown) {
  if (typeof value !== "string" || value.length > 256) return null;
  const text = value.normalize("NFC");
  return [...text].length <= 128 ? text : null;
}

export function verifyLoginPassword(service: ReturnType<typeof passwordService>, candidate: unknown, verifier: string | null,
                                    account?: string) {
  const value = normalized(candidate);
  if (value === null || value.length === 0) throw new HttpError(400, "invalid_credentials", "Enter your email and password.");
  return account === undefined ? service.check(value, verifier) : service.checkLogin(value, verifier, account);
}

function newPassword(value: unknown, email: string) {
  const text = normalized(value);
  if (!text || [...text].length < 15) {
    throw new HttpError(400, "password_length", "Choose a password between 15 and 128 characters.");
  }
  const simple = text.toLowerCase().replace(/[^a-z0-9]/g, "");
  if (common.has(simple) || /^(.)\1+$/.test(text) || simple === email.replace(/[^a-z0-9]/g, "")) {
    throw new HttpError(400, "common_password", "Choose a less predictable passphrase.");
  }
  return text;
}

type PasswordAccount = { email: string; verifier: string | null; legacyHash: string | null; version: number };
const credentialFields = `email, password_verifier AS verifier, access_key_hash AS legacyHash, credential_version AS version`;

export async function settings(request: Request, env: Env) {
  const read = request.method === "GET";
  const actor = await (read ? requireSession : requireWriteSession)(request, env);
  if (actor.workspace !== "review") throw new HttpError(403, "review_required", "Sign in to manage your account.");
  const service = passwordService(env, actor.id);
  const account = await env.DB.prepare(`SELECT ${credentialFields} FROM accounts WHERE id = ?`)
    .bind(actor.id).first<PasswordAccount>();
  if (!account) throw new HttpError(401, "sign_in_required", "Sign in to continue.");
  if (read) return json({ email: account.email, hasPassword: !!account.verifier, displayName: actor.displayName });

  const data = await readObject(request);
  const email = typeof data.email === "string" ? data.email.trim().toLowerCase() : "";
  if (!email || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpError(400, "invalid_email", "Enter a valid email address.");
  }
  const changingPassword = !account.verifier || !!data.newPassword;
  const next = changingPassword ? newPassword(data.newPassword, email) : null;
  await rateLimit(request, env.AUTH_LIMIT, "settings:" + actor.id);
  const current = data.currentCredential;
  const verified = account.verifier ? await verifyLoginPassword(service, current, account.verifier)
    : typeof current === "string" && legacyPattern.test(current) && !!account.legacyHash
      && timingSafeEqual(Buffer.from(digest(current)), Buffer.from(account.legacyHash));
  if (!verified) throw new HttpError(403, "invalid_credentials", "The current credential is incorrect.");
  if (next === null && email === account.email) return json({ signInAgain: false });
  const verifier = next === null ? account.verifier : await service.derive(next);
  const saved = await env.DB.prepare(`UPDATE accounts SET email = ?, password_verifier = ?, access_key_hash = NULL,
    credential_version = credential_version + 1, recovery_hash = NULL, recovery_expires = NULL
    WHERE id = ? AND workspace = 'review' AND enabled = 1 AND credential_version = ?
      AND EXISTS (SELECT 1 FROM sessions WHERE account_id = accounts.id AND session_id = ? AND expires_at > unixepoch())
      AND NOT EXISTS (SELECT 1 FROM accounts AS other WHERE other.email = ? AND other.id <> accounts.id)`)
    .bind(email, verifier, actor.id, account.version, actor.sessionId, email).run();
  if (!saved.meta.changes) throw new HttpError(409, "account_changed", "Those details could not be saved. Check the email or sign in again.");
  return json({ signInAgain: true });
}

export async function recoverPassword(request: Request, env: Env) {
  allowChannel(request, "browser");
  const { code, password } = await readObject(request);
  if (typeof code !== "string" || !legacyPattern.test(code)) {
    throw new HttpError(400, "invalid_recovery", "Open a current setup or reset link.");
  }
  await rateLimit(request, env.AUTH_LIMIT);
  const hash = digest(code);
  const account = await env.DB.prepare(`SELECT id, email, credential_version AS version FROM accounts
    WHERE workspace = 'review' AND enabled = 1 AND recovery_hash = ? AND recovery_expires > unixepoch()`)
    .bind(hash).first<{ id: string; email: string; version: number }>();
  if (!account) throw new HttpError(400, "invalid_recovery", "This setup or reset link has expired or been used.");
  const verifier = await passwordService(env, account.id).derive(newPassword(password, account.email));
  const saved = await env.DB.prepare(`UPDATE accounts SET password_verifier = ?, access_key_hash = NULL,
    recovery_hash = NULL, recovery_expires = NULL, credential_version = credential_version + 1
    WHERE id = ? AND enabled = 1 AND credential_version = ? AND recovery_hash = ? AND recovery_expires > unixepoch()`)
    .bind(verifier, account.id, account.version, hash).run();
  if (!saved.meta.changes) throw new HttpError(400, "invalid_recovery", "This setup or reset link has expired or been used.");
  return json({ saved: true });
}
