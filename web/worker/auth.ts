import { Buffer } from "node:buffer";
import { createHash, randomBytes, timingSafeEqual } from "node:crypto";
import type { Role, Session } from "../shared/api";
import { HttpError, json, readObject } from "./http";
import type { PasswordVerifier } from "./password-verifier";
import { passwordService, verifyLoginPassword } from "./passwords";

export interface Env {
  DB: D1Database;
  AUTH_LIMIT: RateLimit;
  DEMO_LIMIT: RateLimit;
  PASSWORDS?: DurableObjectNamespace<PasswordVerifier>;
  PILOT_GATE?: string;
  PILOT_PRIVATE?: string;
}

type Channel = "browser" | "desktop";
type Workspace = "review" | "demo";

interface Account {
  id: string;
  workspace: Workspace;
  displayName: string;
  role: Role;
}

export interface ActiveSession extends Account {
  expiresAt: number;
  sessionId: string | null;
}

const accountFields = "id, workspace, display_name AS displayName, role";
const cookieName = "__Host-rim-session";
const tokenPattern = /^[0-9a-f]{64}$/;
const accessKeyPattern = /^[A-Za-z0-9_-]{43}$/;
const demoAccounts = new Map([
  ["operations", "demo-agent"],
  ["customer", "demo-guest"],
]);

function sessionCookie(token: string, maxAge: number): string {
  return `${cookieName}=${token}; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age=${maxAge}`;
}

function publicSession(account: ActiveSession): Session {
  return {
    displayName: account.displayName,
    role: account.role,
    demo: account.workspace === "demo",
    expiresAt: new Date(account.expiresAt * 1000).toISOString(),
  };
}

export function allowChannel(request: Request, channel: Channel) {
  const url = new URL(request.url);
  const origin = request.headers.get("Origin");
  const isLocal = url.hostname === "localhost" || url.hostname === "127.0.0.1";
  const allowed = channel === "desktop"
    ? !request.headers.has("Origin") && !request.headers.has("Sec-Fetch-Site")
    : origin === url.origin && !request.headers.has("Authorization");
  if (!allowed || (url.protocol !== "https:" && !isLocal)) {
    throw new HttpError(403, "request_origin", "This sign-in request is not allowed from this origin.");
  }
}

function sessionToken(request: Request, channel: Channel): string | undefined {
  const token = channel === "desktop"
    ? request.headers.get("Authorization")?.match(/^Bearer ([0-9a-f]{64})$/i)?.[1]
    : request.headers.get("Cookie")?.split(";").map(part => part.trim())
      .find(part => part.startsWith(`${cookieName}=`))?.slice(cookieName.length + 1);
  if (token && tokenPattern.test(token)) return token;
}

export function digest(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

export async function rateLimit(request: Request, limiter: RateLimit, key = request.headers.get("CF-Connecting-IP") ?? "local") {
  if (!(await limiter.limit({ key })).success) {
    throw new HttpError(429, "try_later", "Too many attempts. Try again in a minute.");
  }
}

async function startSession(db: D1Database, account: Account, channel: Channel, verifiedKeyHash: string | null,
                            credentialVersion: number | null = null): Promise<Response> {
  const token = randomBytes(32).toString("hex");
  const now = Math.floor(Date.now() / 1000);
  const demo = account.workspace === "demo";
  const maxAge = demo ? 15 * 60 : 2 * 60 * 60;
  const expiresAt = now + maxAge;
  const [, inserted] = await db.batch([
    db.prepare(`DELETE FROM sessions WHERE token_hash IN (
      SELECT token_hash FROM sessions WHERE expires_at <= ? ORDER BY expires_at LIMIT 32
    )`).bind(now),
    db.prepare(`INSERT INTO sessions (token_hash, account_id, workspace, channel, expires_at, session_id)
      SELECT ?, ?, ?, ?, ?, ? WHERE EXISTS (
        SELECT 1 FROM accounts WHERE id = ? AND enabled = 1 AND role = ? AND access_key_hash IS ?
          AND (? IS NULL OR credential_version = ?)
      ) AND (
        SELECT COUNT(*) FROM sessions WHERE account_id = ? AND expires_at > ?
      ) < ?`).bind(digest(token), account.id, account.workspace, channel, expiresAt, randomBytes(16).toString("hex"),
      account.id, account.role, verifiedKeyHash, credentialVersion, credentialVersion,
      account.id, now, demo ? 30 : 8),
  ]);
  if (inserted.meta.changes !== 1) {
    throw new HttpError(429, "session_limit", "Too many active sessions. Sign out of another session or wait for it to expire.");
  }

  const session = publicSession({ ...account, expiresAt, sessionId: null });
  if (channel === "desktop") return json({ session, token, tokenType: "Bearer" });
  return json({ session }, 200, { "Set-Cookie": sessionCookie(token, maxAge) });
}

export async function login(request: Request, env: Env, channel: Channel): Promise<Response> {
  allowChannel(request, channel);
  const { email, accessKey, password } = await readObject(request);
  const withPassword = password !== undefined;
  if (typeof email !== "string" || email.length > 254 || (!withPassword &&
      (typeof accessKey !== "string" || !accessKeyPattern.test(accessKey)))) {
    throw new HttpError(400, "invalid_credentials", "Enter an email address and the generated access key.");
  }
  await rateLimit(request, env.AUTH_LIMIT);
  if (withPassword) {
    const address = email.trim().toLowerCase();
    const account = await env.DB.prepare(`SELECT ${accountFields}, access_key_hash AS accessKeyHash,
      password_verifier AS verifier, credential_version AS version
      FROM accounts WHERE workspace = 'review' AND enabled = 1 AND email = ?`)
      .bind(address).first<Account & { accessKeyHash: string | null; verifier: string | null; version: number }>();
    const verified = await verifyLoginPassword(passwordService(env, account?.id ?? address), password,
      account?.verifier ?? null, account?.id ?? "unknown");
    if (verified === null) throw new HttpError(429, "try_later", "Too many attempts. Try again in a minute.");
    if (!verified || !account) throw new HttpError(401, "invalid_credentials", "The email address or password is incorrect.");
    return startSession(env.DB, account, channel, account.accessKeyHash, account.version);
  }
  const account = await env.DB.prepare(`SELECT ${accountFields}, access_key_hash AS accessKeyHash
    FROM accounts WHERE workspace = 'review' AND email = ? AND enabled = 1 AND access_key_hash IS NOT NULL`)
    .bind(email.trim().toLowerCase()).first<Account & { accessKeyHash: string }>();
  if (!account || !tokenPattern.test(account.accessKeyHash)
    || typeof accessKey !== "string" || !timingSafeEqual(Buffer.from(digest(accessKey), "hex"), Buffer.from(account.accessKeyHash, "hex"))) {
    throw new HttpError(401, "invalid_credentials", "The email address or access key is incorrect.");
  }

  return startSession(env.DB, account, channel, account.accessKeyHash);
}

export async function startDemo(request: Request, env: Env): Promise<Response> {
  allowChannel(request, "browser");
  const { experience } = await readObject(request);
  const id = typeof experience === "string" ? demoAccounts.get(experience) : undefined;
  if (!id) throw new HttpError(400, "invalid_experience", "Choose the customer account or rental desk.");
  await rateLimit(request, env.DEMO_LIMIT);
  const account = await env.DB.prepare(`SELECT ${accountFields} FROM accounts WHERE id = ? AND workspace = 'demo'`)
    .bind(id).first<Account>();
  if (!account) throw new HttpError(503, "demo_unavailable", "Public access is temporarily unavailable.");
  return startSession(env.DB, account, "browser", null);
}

export async function findSession(request: Request, env: Env): Promise<ActiveSession | null> {
  const channel = request.headers.has("Authorization") ? "desktop" : "browser";
  if (channel === "desktop") allowChannel(request, channel);
  const token = sessionToken(request, channel);
  if (token) {
    const session = await env.DB.prepare(`SELECT accounts.id, accounts.workspace,
      accounts.display_name AS displayName, accounts.role, sessions.expires_at AS expiresAt, sessions.session_id AS sessionId
      FROM sessions JOIN accounts ON accounts.id = sessions.account_id
      WHERE token_hash = ? AND channel = ? AND expires_at > ? AND accounts.enabled = 1`)
      .bind(digest(token), channel, Math.floor(Date.now() / 1000)).first<ActiveSession>();
    return session;
  }
  return null;
}

export async function requireSession(request: Request, env: Env): Promise<ActiveSession> {
  const session = await findSession(request, env);
  if (!session) throw new HttpError(401, "sign_in_required", "Sign in to continue.");
  return session;
}

export async function requireWriteSession(request: Request, env: Env): Promise<ActiveSession> {
  allowChannel(request, request.headers.has("Authorization") ? "desktop" : "browser");
  const session = await requireSession(request, env);
  if (session.workspace === "demo") {
    throw new HttpError(403, "demo_read_only", "Public access is read-only. Sign in with an authorised account to make changes.");
  }
  return session;
}

export async function getSession(request: Request, env: Env): Promise<Response> {
  return json({ session: publicSession(await requireSession(request, env)) });
}

export async function logout(request: Request, env: Env): Promise<Response> {
  const channel = request.headers.has("Authorization") ? "desktop" : "browser";
  allowChannel(request, channel);
  const token = sessionToken(request, channel);
  if (token) {
    await env.DB.prepare("DELETE FROM sessions WHERE token_hash = ? AND channel = ?")
      .bind(digest(token), channel).run();
  }
  return json({ session: null }, 200, channel === "browser"
    ? { "Set-Cookie": sessionCookie("", 0) } : undefined);
}
