import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";

async function readFixture(name) {
  const source = await readFile(new URL(`../.wrangler/macro1-preview-${name}.json`, import.meta.url), "utf8");
  return JSON.parse(source.replace(/^\uFEFF/, ""));
}

const [[url], { RIM_PREVIEW_KEY }, [admin, agent, ari, leo], { deployment }] = await Promise.all([
  readFixture("url"), readFixture("secret"), readFixture("access-keys"), readFixture("receipt"),
]);
const { hostname, origin, protocol } = new URL(url);
const prefix = `${deployment.id.slice(0, 8)}-rentinmotion-connected.`;
assert.ok(protocol === "https:" && hostname.startsWith(prefix)
  && hostname.endsWith(".workers.dev"), "Expected the dedicated HTTPS Cloudflare Preview");

const results = [];

async function check(label, path, status, { method = "GET", headers = {}, payload, authorized = true } = {}) {
  const start = performance.now();
  const response = await fetch(`${origin}${path}`, {
    method,
    redirect: "error",
    signal: AbortSignal.timeout(20_000),
    headers: {
      ...(authorized && { "X-RIM-Preview-Key": RIM_PREVIEW_KEY }),
      ...(payload && { "Content-Type": "application/json" }),
      ...headers,
    },
    body: payload && JSON.stringify(payload),
  });
  const body = await response.text();
  const result = {
    label, status: response.status, expected: status,
    wallMs: Math.round(performance.now() - start), ray: response.headers.get("CF-Ray"),
    exceededCpu: !response.ok && /\b1102\b|exceeded (?:CPU|resource) limits/i.test(body),
  };
  results.push(result);
  console.log(JSON.stringify(result));
  assert.equal(response.status, status, label);
  return { body, headers: response.headers };
}

async function reviewSession(label, credentials, role, browser) {
  const path = browser ? "/api/auth/login" : "/api/auth/token";
  const headers = browser ? { Origin: origin } : {};
  const response = await check(label, path, 200, { method: "POST", payload: credentials, headers });
  const { session, token } = JSON.parse(response.body);
  assert.equal(session.role, role);
  assert.equal(session.demo, false);
  return browser ? cookie(response) : { Authorization: `Bearer ${token}` };
}

function cookie(response) {
  const header = response.headers.get("Set-Cookie") ?? "";
  assert.ok(/^__Host-rim-session=[0-9a-f]{64}; Path=\/; Secure; HttpOnly; SameSite=Strict; Max-Age=\d+$/.test(header),
    "Expected a secure browser cookie");
  return { Cookie: header.split(";")[0] };
}

async function bookings(label, headers, expectedIds) {
  const { body } = await check(label, "/api/bookings", 200, { headers });
  assert.deepEqual(JSON.parse(body).bookings.map(booking => booking.id), expectedIds);
}

async function signOut(label, headers) {
  const originHeader = headers.Cookie ? { Origin: origin } : {};
  await check(`${label} logout`, "/api/auth/logout", 200, { method: "POST", headers: { ...originHeader, ...headers } });
  await check(`${label} revoked`, "/api/auth/session", 401, { headers });
}

try {
  await check("gate denies public assets", "/", 404, { authorized: false });
  await check("gate denies public API", "/api/health", 404, { authorized: false });
  const page = await check("Vite page", "/", 200);
  assert.match(page.body, /<title>RENTinMOTION/);
  const { body: health } = await check("D1 health", "/api/health", 200);
  assert.deepEqual(JSON.parse(health), { status: "ok", database: "d1", vehicleCount: 6 });
  const { body: catalogue } = await check("D1 catalogue", "/api/catalogue", 200);
  assert.equal(JSON.parse(catalogue).vehicles.length, 6);
  await check("anonymous bookings", "/api/bookings", 401);

  const adminSession = await reviewSession("administrator browser sign-in", admin, "administrator", true);
  await check("administrator summary", "/api/admin/summary", 200, { headers: adminSession });
  await signOut("administrator", adminSession);
  const agentSession = await reviewSession("rental agent desktop sign-in", agent, "rental_agent", false);
  await bookings("rental agent bookings", agentSession, ["R-1001", "R-1002"]);
  await check("agent denied administrator summary", "/api/admin/summary", 403, { headers: agentSession });
  await signOut("agent", agentSession);

  for (const [account, name, own, other] of [[ari, "Ari", "R-1001", "R-1002"], [leo, "Leo", "R-1002", "R-1001"]]) {
    const session = await reviewSession(`${name} browser sign-in`, account, "customer", true);
    await bookings(`${name} bookings`, session, [own]);
    await check(`${name} cannot see other booking`, `/api/bookings/${other}`, 404, { headers: session });
    await signOut(name, session);
  }

  const wrongKey = randomBytes(32).toString("base64url");
  await check("wrong access key", "/api/auth/login", 401, {
    method: "POST", payload: { ...admin, accessKey: wrongKey }, headers: { Origin: origin },
  });
  await check("cross-origin sign-in", "/api/auth/login", 403, {
    method: "POST", payload: { email: admin.email, accessKey: wrongKey }, headers: { Origin: "https://example.invalid" },
  });
  for (const round of [1, 2, 3]) {
    const session = await reviewSession(`repeat access-key sign-in ${round}`, admin, "administrator", true);
    await signOut(`repeat ${round}`, session);
  }

  for (const [experience, role, records] of [
    ["customer", "customer", ["D-1001"]], ["operations", "rental_agent", ["D-1001", "D-1002"]],
  ]) {
    const response = await check(`demo ${role} entry`, "/api/auth/demo", 200, {
      method: "POST", payload: { experience }, headers: { Origin: origin },
    });
    const { session } = JSON.parse(response.body);
    assert.equal(session.role, role);
    assert.equal(session.demo, true);
    assert.ok(Date.parse(session.expiresAt) <= Date.now() + 15 * 60_000);
    const headers = cookie(response);
    await bookings(`demo ${role} bookings`, headers, records);
    await check(`demo ${role} cannot see review record`, "/api/bookings/R-1001", 404, { headers });
    await signOut(`demo ${role}`, headers);
  }
} finally {
  await writeFile(new URL("../.wrangler/macro1-preview-smoke-results.json", import.meta.url), JSON.stringify(results, null, 2));
}
