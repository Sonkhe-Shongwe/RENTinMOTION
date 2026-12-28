import { randomBytes, randomUUID } from "node:crypto";
import type { AccountSession, ManagedAccount, Role } from "../shared/api";
import { digest, requireSession, requireWriteSession } from "./auth";
import type { ActiveSession, Env } from "./auth";
import { HttpError, json, notFound, readObject } from "./http";

type AccountRow = Omit<ManagedAccount, "enabled" | "provisioned" | "currentAccount" | "hasBookings"> & {
  enabled: number;
  provisioned: number;
  hasBookings: number;
};

const roles = new Set<Role>(["administrator", "rental_agent", "customer"]);
const publicFields = `id, email, display_name AS displayName, role, enabled,
  (access_key_hash IS NOT NULL OR password_verifier IS NOT NULL) AS provisioned,
  EXISTS (SELECT 1 FROM bookings WHERE workspace = accounts.workspace AND owner_id = accounts.id) AS hasBookings`;
const setupSeconds = 30 * 60;
const pageSize = 30;
const liveAdmin = `EXISTS (
  SELECT 1 FROM sessions AS actor_session JOIN accounts AS actor ON actor.id = actor_session.account_id
  WHERE actor_session.session_id = ? AND actor.id = ? AND actor_session.workspace = 'review'
    AND actor.role = 'administrator' AND actor.enabled = 1 AND actor_session.expires_at > unixepoch()
)`;

function accountView(row: AccountRow, actor: ActiveSession): ManagedAccount {
  return { ...row, enabled: !!row.enabled, provisioned: !!row.provisioned,
    hasBookings: !!row.hasBookings, currentAccount: row.id === actor.id };
}

function assignment(role: unknown, enabled: unknown): asserts role is Role {
  if (!roles.has(role as Role) || typeof enabled !== "boolean") {
    throw new HttpError(400, "invalid_role_status", "Choose a role and account status.");
  }
}

function displayName(value: unknown) {
  const name = typeof value === "string" ? value.trim() : "";
  return name.length >= 2 && name.length <= 100 && !/[\u0000-\u001f\u007f]/.test(name) ? name : null;
}

async function administrator(request: Request, env: Env, write: boolean) {
  const actor = await (write ? requireWriteSession : requireSession)(request, env);
  if (actor.workspace !== "review" || actor.role !== "administrator") {
    throw new HttpError(403, "administrator_required", "Account management requires an administrator.");
  }
  return actor;
}

async function accountById(db: D1Database, id: string) {
  const row = await db.prepare(`SELECT ${publicFields} FROM accounts WHERE id = ? AND workspace = 'review'`)
    .bind(id).first<AccountRow>();
  if (!row) throw notFound();
  return row;
}

export async function accountRegister(request: Request, env: Env) {
  const actor = await administrator(request, env, request.method !== "GET");
  const db = env.DB;
  if (request.method === "GET") {
    const query = new URL(request.url).searchParams;
    const term = (query.get("q") ?? "").trim().toLowerCase().slice(0, 120);
    const page = Number(query.get("page") ?? 1);
    if (!Number.isSafeInteger(page) || page < 1 || page > 10_000) {
      throw new HttpError(400, "invalid_page", "Choose a valid page.");
    }
    const { results } = await db.prepare(`SELECT ${publicFields} FROM accounts WHERE workspace = 'review'
      AND (instr(lower(display_name), ?) > 0 OR instr(lower(email), ?) > 0)
      ORDER BY display_name COLLATE NOCASE, id LIMIT ? OFFSET ?`)
      .bind(term, term, pageSize + 1, (page - 1) * pageSize).all<AccountRow>();
    return json({ accounts: results.slice(0, pageSize).map(row => accountView(row, actor)), page, hasNext: results.length > pageSize });
  }

  const data = await readObject(request);
  const email = typeof data.email === "string" ? data.email.trim().toLowerCase() : "";
  const name = displayName(data.displayName);
  assignment(data.role, true);
  if (!name || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpError(400, "invalid_account", "Enter a name and valid email address.");
  }
  const id = randomUUID();
  const accessKey = randomBytes(32).toString("base64url");
  const passwords = !!env.PASSWORDS;
  const result = await db.prepare(`INSERT INTO accounts (id, workspace, email, display_name, role, access_key_hash,
      recovery_hash, recovery_expires)
    SELECT ?, 'review', ?, ?, ?, ?, ?, ? WHERE ${liveAdmin}
    ON CONFLICT(email) DO NOTHING`)
    .bind(id, email, name, data.role, passwords ? null : digest(accessKey), passwords ? digest(accessKey) : null,
      passwords ? Math.floor(Date.now() / 1000) + setupSeconds : null, actor.sessionId, actor.id).run();
  if (!result.meta.changes) {
    await administrator(request, env, true);
    throw new HttpError(409, "email_in_use", "An account with that email address already exists.");
  }
  return json({ account: accountView(await accountById(db, id), actor),
    ...(passwords ? { recoveryCode: accessKey } : { accessKey }) }, 201);
}

export async function renameOwnAccount(request: Request, env: Env) {
  const actor = await requireWriteSession(request, env);
  const data = await readObject(request);
  const name = displayName(data.displayName);
  if (!name) throw new HttpError(400, "invalid_display_name", "Enter a display name between 2 and 100 characters.");

  const saved = await env.DB.prepare(`UPDATE accounts SET display_name = ?
    WHERE id = ? AND workspace = 'review' AND enabled = 1
      AND EXISTS (SELECT 1 FROM sessions WHERE account_id = accounts.id AND session_id = ? AND expires_at > unixepoch())`)
    .bind(name, actor.id, actor.sessionId).run();
  if (!saved.meta.changes) throw new HttpError(401, "sign_in_required", "Sign in to continue.");
  return json({ displayName: name });
}

export async function updateAccount(request: Request, env: Env, id: string, action: "update" | "reset") {
  const actor = await administrator(request, env, true);
  const db = env.DB;
  const account = await accountById(db, id);
  if (action === "reset") {
    const accessKey = randomBytes(32).toString("base64url");
    if (env.PASSWORDS) {
      const saved = await db.prepare(`UPDATE accounts SET recovery_hash = ?, recovery_expires = unixepoch() + ?
        WHERE id = ? AND workspace = 'review' AND enabled = 1 AND ${liveAdmin}`)
        .bind(digest(accessKey), setupSeconds, id, actor.sessionId, actor.id).run();
      if (!saved.meta.changes) throw new HttpError(409, "reset_unavailable", "Activate the account before issuing a reset link.");
      return json({ recoveryCode: accessKey, signInAgain: false });
    }
    const saved = await db.prepare(`UPDATE accounts SET access_key_hash = ?
      WHERE id = ? AND workspace = 'review' AND ${liveAdmin}`)
      .bind(digest(accessKey), id, actor.sessionId, actor.id).run();
    if (!saved.meta.changes) throw new HttpError(401, "sign_in_required", "Sign in to continue.");
    return json({ accessKey, signInAgain: id === actor.id });
  }
  const data = await readObject(request);
  const name = data.displayName === undefined ? null : displayName(data.displayName);
  if (data.displayName !== undefined && !name) {
    throw new HttpError(400, "invalid_display_name", "Enter a display name between 2 and 100 characters.");
  }
  const role = data.role === undefined ? account.role : data.role;
  const enabled = data.enabled === undefined ? !!account.enabled : data.enabled;
  assignment(role, enabled);
  if (account.id === actor.id && (role !== account.role || !enabled)) {
    throw new HttpError(409, "own_account", "Ask another administrator to change your own role or account status.");
  }
  if ((data.role !== undefined || data.enabled !== undefined) && enabled && !account.provisioned && !env.PASSWORDS) {
    throw new HttpError(409, "key_required", "Issue an access key before activating this account.");
  }
  try {
    const saved = await db.prepare(`UPDATE accounts SET display_name = COALESCE(?, display_name),
      role = COALESCE(?, role), enabled = COALESCE(?, enabled)
      WHERE id = ? AND workspace = 'review' AND ${liveAdmin}`)
      .bind(name, data.role === undefined ? null : role, data.enabled === undefined ? null : Number(enabled), id, actor.sessionId, actor.id).run();
    if (!saved.meta.changes) throw new HttpError(401, "sign_in_required", "Sign in to continue.");
  } catch (error) {
    if (error instanceof Error && error.message.includes("last_administrator")) {
      throw new HttpError(409, "last_administrator", "Keep at least one active administrator.");
    }
    throw error;
  }
  return json({ account: accountView(await accountById(db, id), actor) });
}

export async function deleteAccount(request: Request, env: Env, id: string) {
  const actor = await administrator(request, env, true);
  if (id === actor.id) throw new HttpError(409, "own_account", "Ask another administrator to manage your account.");

  // Both statements use the same eligibility rule and commit in one D1 transaction.
  const eligibleAccount = `SELECT target.id FROM accounts AS target
    WHERE target.id = ? AND target.workspace = 'review' AND target.id <> ? AND ${liveAdmin}
      AND NOT EXISTS (SELECT 1 FROM bookings WHERE workspace = target.workspace AND owner_id = target.id)`;
  const parameters = [id, actor.id, actor.sessionId, actor.id];
  const [, deleted] = await env.DB.batch([
    env.DB.prepare(`DELETE FROM sessions WHERE workspace = 'review' AND account_id IN (${eligibleAccount})`).bind(...parameters),
    env.DB.prepare(`DELETE FROM accounts WHERE id IN (${eligibleAccount})`).bind(...parameters),
  ]);
  if (!deleted.meta.changes) {
    await administrator(request, env, true);
    await accountById(env.DB, id);
    throw new HttpError(409, "account_has_bookings", "This account has rental records. Set it to Inactive to remove access and keep its history.");
  }
  return json({ deleted: true });
}

export async function accountSessions(request: Request, env: Env, accountId?: string) {
  const write = request.method === "POST";
  const actor = await (accountId ? administrator(request, env, write)
    : (write ? requireWriteSession(request, env) : requireSession(request, env)));
  if (actor.workspace !== "review") throw new HttpError(403, "review_required", "Sign in with an authorised account to manage sessions.");
  const id = accountId ?? actor.id;
  if (accountId) await accountById(env.DB, id);
  if (!write) {
    const { results } = await env.DB.prepare(`SELECT session_id AS id, channel, expires_at AS expires
      FROM sessions WHERE workspace = 'review' AND account_id = ? AND expires_at > unixepoch()
        AND session_id IS NOT NULL ORDER BY expires_at DESC, session_id`)
      .bind(id).all<{ id: string; channel: AccountSession["channel"]; expires: number }>();
    return json({ sessions: results.map(({ id: sessionId, channel, expires }): AccountSession => ({
      id: sessionId, channel, expiresAt: new Date(expires * 1000).toISOString(), current: sessionId === actor.sessionId,
    })) });
  }

  const { sessionId } = await readObject(request);
  if (sessionId !== undefined && (typeof sessionId !== "string" || !/^[0-9a-f]{32}$/.test(sessionId))) {
    throw new HttpError(400, "invalid_session", "Choose a valid session.");
  }
  if (sessionId === actor.sessionId) throw new HttpError(409, "current_session", "Use Sign out to close this session.");
  const scope = accountId ? `AND ${liveAdmin}` : "";
  const result = await env.DB.prepare(`DELETE FROM sessions WHERE workspace = 'review' AND account_id = ?
    AND session_id IS NOT ? AND (? IS NULL OR session_id = ?) ${scope}`)
    .bind(id, actor.sessionId, sessionId ?? null, sessionId ?? null, ...(accountId ? [actor.sessionId, actor.id] : [])).run();
  return json({ revoked: result.meta.changes });
}
