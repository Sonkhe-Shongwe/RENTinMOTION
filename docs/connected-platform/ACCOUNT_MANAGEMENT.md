# RENTinMOTION 2.1.0 | Authentication and account management

## Sign in and manage access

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

Cloudflare documents a Free limit of 10 ms of Worker CPU per HTTP request. The project's earlier hosted scrypt test took 179–259 ms across eight verifications. The accepted generated-key build previously used 0–3 ms for 35 observed API invocations. Those measurements belong to the earlier candidate. This account-management release has been verified locally and has no fresh hosted CPU measurements. [Cloudflare CPU limits](https://developers.cloudflare.com/workers/platform/limits/#cpu-time) · [Hosted P0 evidence](MACRO_1.md#p0-feasibility)

Owner-chosen passwords require salted, deliberately costly verifier storage. The tested configuration exceeds the Free CPU budget, and this pass found no verified password configuration for the current architecture. The current release keeps the previously approved generated keys. [NIST verifier requirements](https://pages.nist.gov/800-63-4/sp800-63b.html#verifier-requirements) · [OWASP password storage guidance](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)

If the owner wants to replace issued keys, a passkey feasibility trial could retain Workers and D1. It would need owner approval for browser-mediated Windows sign-in, device enrollment and account recovery. Conventional passwords would require a verified Free-compatible verifier or a change in hosting or service constraints. The current R0 architecture and release holds remain in effect.
