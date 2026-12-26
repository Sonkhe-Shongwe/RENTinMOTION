# RENTinMOTION 2.1.0 | Authentication and account management

## Password pilot for owner review

The local 2.1.0 candidate supports email and a user-chosen password in the web customer portal, web rental desk and Windows Connected Workspace. The owner selects the initial password through a private setup link and can then change their own email and password under **My account** or **Account settings**. Saving an email or password change requires the current credential and ends existing sessions. The email is a sign-in identifier. The pilot does not send email or claim to verify a mailbox. Once an account sets a password, its previous access key is retired. The existing key path remains available during migration for other accounts.

Administrators use **Accounts** to create users, assign roles, activate or deactivate accounts, revoke sessions and issue setup or reset links. A link expires after 30 minutes and can be redeemed once. Redemption saves the new password, ends previous sessions and retires old credentials. The account holder sets a password on the local web form even if the link came from Windows. An account can sign in through either client afterwards. A separate trusted operator recovery process is required if all administrators lose access. Keep a second administrator for the pilot if that recovery scenario needs to be tested.

The browser and Windows controls mask credential fields by default and offer **Show** and **Hide** during entry. The shared Worker sends verification to one of four private SQLite-backed Durable Object instances through an internal binding. D1 stores a versioned scrypt verifier and per-password random salt, and stores only a digest of each temporary recovery code. The pilot applies the 15–128 character policy, the small offline blocklist of common and product-specific choices, and per-source and per-account login throttles. Expanding the offline blocklist and deciding the long-term recovery channel remain adoption decisions. The independent Local Workspace retains its existing ledger and launch behavior.

### Local verification

- Migration 0008 preserved the original seven account rows, their credential digests, 52 bookings and six vehicles. SQLite integrity and foreign-key checks passed, and a pre-migration copy is retained in the local evidence folder.
- From `web`, `npm run typecheck` and `npm test` passed all 12 checks. The suite covered password policy, one-time and expired recovery, role and workspace isolation, deactivation and activation, self-service changes, session revocation, and the stored verifier format without a retained legacy credential on an enrolled account.
- Windows Qt 6.10.2 ran `web/scripts/test-native-connected.mjs` and `--offline-parity-smoke` successfully. The test enrolled the administrator through the native settings path and used the resulting password in both clients. It also exercised shared rental operations and the agent role. Accounts and My account capture sets include normal and compact layouts in `build/owner-acceptance/password-review`. The browser sign-in view was checked with a real **Show/Hide** interaction and the field returned to the masked state.

### Hosted verification and adoption gate

The owner approved a private Cloudflare Free pilot. Current plan confirmation is pending because the available OAuth session could not read billing and the dashboard requested sign-in. No new hosted database, Worker, Durable Object namespace, preview route or production change has been made. Once the active Free plan is confirmed, a dedicated synthetic pilot can use a separate disposable D1 database and a header-gated preview with production routes disabled. Hosted CPU, latency, memory and quota results are pending. Final packaging, production promotion and publication remain paused. [Free billing limits](https://developers.cloudflare.com/durable-objects/platform/pricing/)

## Sign in and manage access

This section records the earlier access-key baseline, which remains applicable to accounts awaiting password enrollment and the prior release.

The local review uses the existing email addresses and generated access keys. For new accounts and resets, **Accounts** in the web rental desk or Windows Connected Workspace issues a new key and displays it once. Save it in a password manager or transfer it privately to the account holder. The web sign-in fields support browser password managers. The Windows client keeps its bearer session in memory and accepts a key pasted from an approved password manager. Existing owner keys remain valid until reset. The original sign-in file belongs to the earlier review setup and can be kept privately for still-valid keys.

| Role | Access |
| --- | --- |
| Administrator | Search and page through review accounts, create customer and staff accounts, assign roles, activate or deactivate accounts, issue or reset credentials, inspect sessions and end one or all applicable sessions. |
| Rental agent | Manage their own sessions and use authorised rental operations. |
| Customer | Manage their own sessions and use their own booking records. |
| Public read-only visitor | View the configured public experience. Account administration and personal session controls are restricted to signed-in review accounts. |
| Windows Local Workspace | Opens its existing independent ledger through the Windows user. |

The service stores a digest of the generated credential. The account register never returns stored credentials. A reset, role change or activation change revokes the affected account's sessions. A disabled account cannot sign in. The current session is ended through **Sign out**, or immediately by resetting its credential. An administrator needs a second administrator to change their own role or deactivate their account. The database protects the last active administrator. Existing booking ownership remains attached to the original account ID. People need an administrator to issue a key or reset it. Email delivery and self-service recovery would require a separate product decision.

Windows Connected defaults to the existing HTTPS Workers address. Launching it with `--connected --owner-review` preconfigures `http://127.0.0.1:8788`. Use **Connection settings** when a trusted service needs to be set explicitly. The normal browser portals use the origin they were opened on. Review administrator features belong to the candidate API and require that API to be available on the selected service.

## Initial administrator setup

For a fresh database, the trusted operator applies the repository migrations and runs `node scripts/bootstrap-admin.mjs --owner-review` from `web` in a private terminal. Use `--local` for the default development database. The command provisions the seeded administrator only when no enabled administrator already has a credential. The operator saves the key displayed once, then uses **Accounts** to issue keys to existing seeded users or create new users. A service restart reuses the stored accounts and does not reapply old credentials.

The operator command also supports `--remote --config <authorised-config>` using the existing Wrangler and D1 authority. That path requires separate approval for the selected hosted target and has not been exercised. There is no public setup endpoint.

## Password feasibility and owner decision

### Feasibility findings

The existing Worker request has 10 ms of CPU on Free. The repository's hosted scrypt candidate measured 179–259 ms of CPU in eight password verifications using `N=32768, r=8, p=3`. The earlier generated-key candidate measured 0–3 ms across 35 observed API calls. Both are historical hosted measurements. [Cloudflare Worker CPU limits](https://developers.cloudflare.com/workers/platform/limits/#cpu-time) · [Hosted P0 evidence](MACRO_1.md#p0-feasibility)

A narrowly scoped SQLite-backed Durable Object is available on Workers Free. Cloudflare documents a 30-second default CPU budget per Durable Object request and daily Free allowances of 100,000 requests and 13,000 GB-seconds of active duration. Exhaustion causes affected operations to fail until the allowance resets. A private binding in the same Worker deployment can run password derivation and verification. D1 can continue to own account, verifier, booking and session records. This adds one Cloudflare resource and a separate quota, with no external provider or planned spend. Confirm current account eligibility and hosted measurements before adopting it. [Durable Object limits](https://developers.cloudflare.com/durable-objects/platform/limits/) · [Free quotas and duration](https://developers.cloudflare.com/durable-objects/platform/pricing/) · [Private bindings and SQLite migrations](https://developers.cloudflare.com/durable-objects/get-started/)

A disposable local Wrangler/workerd probe called a SQLite-backed Durable Object through its binding with native `node:crypto` scrypt, the same work factors and a 48 MiB scrypt memory ceiling. It accepted the correct fictional input and rejected the incorrect input. After warm-up, 12 sequential checks took 236–313 ms wall time with a median of 272 ms. Four simultaneous checks on one instance finished in roughly 0.25–1.05 s, showing the effect of queueing. The probe excluded D1, full login and network geography. These are local wall-clock results and do not verify hosted CPU, peak memory, quota or end-to-end latency.

### Options and estimated effort

| Approach | Day-to-day use and recovery | Security and cost | Estimated engineering effort |
| --- | --- | --- | --- |
| Existing generated keys | Email and saved key in both clients. Administrator issues a replacement. | 256-bit random secrets, existing session revocation and verified historical Free fit. Keys can still be phished or copied. | Available now |
| Email and user-chosen password with a private Durable Object | Same two-field form in Windows and web. A user sets their own passphrase through one-time enrollment or recovery. | A slow salted verifier protects stored credentials. Passwords remain phishable. Adds an internal invocation and Free quota to monitor. | 1–2 engineering days for a hosted feasibility pilot, then roughly 3–5 for migration, recovery, both clients and regression verification |
| Passkeys | Browser sign-in uses a device PIN, biometrics or a security key. Windows can launch the same sign-in in the system browser and exchange a short-lived authorization code for its own session. Recovery needs a second enrolled passkey or verified administrator assistance. | Origin-bound public-key authentication gives the best phishing resistance. A maintained WebAuthn library and hosted performance validation would be needed. No external provider is inherently required. The local review and hosted origins need separate enrollment plans. | Roughly 5–8 engineering days for enrollment, cross-platform sign-in, recovery and verification |

These are planning estimates, excluding owner review. A native Windows Hello integration is a separate option with additional client work. The system-browser approach would reuse the web ceremony and use a standards-based authorization-code flow with PKCE for Windows. [W3C WebAuthn](https://www.w3.org/TR/webauthn-3/) · [Microsoft Windows WebAuthn support](https://learn.microsoft.com/en-us/windows/security/identity-protection/hello-for-business/webauthn-apis) · [RFC 8252 for native apps](https://www.rfc-editor.org/rfc/rfc8252)

### Recommended pilot and acceptance criteria

Approve an isolated hosted pilot for **email and user-chosen passphrases with scrypt in a private Durable Object**, while keeping generated keys available during the pilot. This gives the requested familiar Windows and browser sign-in with the smallest credible Cloudflare-only change. Use the runtime's supported scrypt implementation with a unique random salt and versioned parameters. OWASP prefers Argon2id, but Workers currently omits native Argon2 from `node:crypto`. The tested scrypt parameters are an OWASP-listed profile and avoid an additional runtime dependency. Require at least 15 characters for a password used alone, support at least 64, allow paste and autofill, block commonly used and compromised passwords, and avoid character mix rules or routine expiry. Apply bounded rate limits and request sizes before calling the verifier. [Cloudflare Node crypto support](https://developers.cloudflare.com/workers/runtime-apis/nodejs/crypto/) · [OWASP password storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) · [NIST password guidance](https://pages.nist.gov/800-63-4/sp800-63b.html#passwords)

Preserve account IDs, booking ownership, server-assigned roles, public read-only access and the independent Local Workspace. A signed-in key holder can enroll a password for the existing account, with a single-use, expiring administrator-issued recovery option delivered through a private verified channel. Use a separate operator recovery procedure for loss of all administrator access. The application should use email as the sign-in identifier, with no automated mail step for the fictional `.invalid` accounts. Revoke old sessions and outstanding recovery tokens on reset. Keep the secure same-site browser cookie and in-memory Windows bearer session. Require authorization, active account state and current credential version at session issuance so a concurrent reset cannot renew a stale login. [OWASP recovery guidance](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html)

The isolated hosted pilot should measure front Worker and Durable Object CPU separately, warm and cold sign-in latency, queueing, memory and quota consumption. Exercise correct and incorrect credentials, throttled bursts, revoked sessions, recovery token reuse, deactivation and current-key migration across Windows and web. Keep raw credentials out of logs and metrics. Agree a latency target before the pilot and preserve headroom below the Free quotas. If the measurements or recovery workflow fail acceptance, keep generated keys. Passkeys remain an alternative if the owner prioritizes phishing resistance and approves browser-mediated Windows sign-in and device recovery.

No application changes, hosted resources or deployments were made for this assessment. Final packaging and publication remain paused pending manual product acceptance and the relevant approvals.
