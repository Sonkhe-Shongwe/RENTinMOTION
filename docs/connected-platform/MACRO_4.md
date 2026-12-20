# Macro 4 portfolio release verification

**2026-12-20 · 95/100 accepted · +0 points in Macro 4.** P7 is pending at 0/5. The owner approved both Windows experiences at P5 and authorised P7 under strict R0 and the existing release gates. [P5 acceptance](MACRO_3.md#owner-acceptance-and-macro-3-closure) · [Extension register](STATE.json)

## Guarded hosted verification

- The Cloudflare dashboard showed Free as the active Workers plan at $0. The dedicated synthetic D1 database received migrations `0004_web_operations.sql` and `0005_demo_reporting.sql` via `wrangler d1 migrations apply DB --remote --config wrangler.preview.jsonc`. The original review bookings remained. The final query found two original reserved review bookings, one returned review test booking, 19 demo bookings and zero sessions. Additional expenditure was R0. [Workers limits](https://developers.cloudflare.com/workers/platform/limits/) · [D1 pricing](https://developers.cloudflare.com/d1/platform/pricing/)
- The guarded Cloudflare Preview `p7-verification` validated web source at `ef35c757aa989ace8c9c36c7b21ae9928b01441e`. Deployment `8ea3c8b9-49e3-4a57-a06b-e0469dbd2222` used the existing synthetic D1 database, a 20-minute deadline and an access key stored in Cloudflare secret storage. The preview rejected requests without the key for both the API and the static application bundle. Both web entry pages served the Vite app shell through the guarded route. After the run, the dashboard showed both switches off and the previously authorised preview health request returned HTTP 404. The stable production route stayed disabled throughout. [Preview verification script](../../web/scripts/verify-release-preview.mjs)
- On Windows 11 Pro with Node.js 24.22.0 and Wrangler 4.174.0, `node scripts/verify-release-preview.mjs <preview-url.json> <preview-key.json> <synthetic-accounts.json>` matched 40 expected HTTPS responses. A fresh browser customer booked a vehicle. A rental agent bearer session found the same booking through a filtered staff query, checked it out and returned it. The customer read the returned booking and the administrator's returned contract total increased by the quoted amount. The second customer and operations demo could not open the private booking. The customer demo could not reserve, and customer and rental agent review accounts could not read administrator analytics. All six sessions signed out and subsequent requests using them returned 401. The first run attached a browser `Origin` header to the desktop token endpoint and was correctly rejected. The harness now reproduces the native request. The passing log is `web/.wrangler/p7-verification.log` with SHA-256 `3dba2b77f54f7bac35a67b32662076ec455eae10b84739b1680253add9070271`.
- `npm run typecheck` and `npm test` passed all 11 local web checks. `node scripts/test-native-connected.mjs <installed-2.0.3-exe>` also passed against a fresh local Worker and D1. Earlier verified evidence covers 153 Windows regressions, independent offline operation, native captures, the local update and rollback, and owner visual approval. The hosted run exercised the native bearer API. [Windows evidence](MACRO_3.md#desktop-parity-refinement-for-p5-review) · [Accepted web visuals](MACRO_2.md)
- `wrangler deploy --config .wrangler/p7-release-candidate.jsonc --dry-run --outdir .wrangler/p7-release-build` built the canonical Worker entry and 23 web assets against the dedicated synthetic D1 binding. The local candidate configuration keeps production and preview routing disabled. [Wrangler deployment options](https://developers.cloudflare.com/workers/wrangler/commands/workers/#deploy)

| Hosted request | HTTP result | Cloudflare Ray ID |
| --- | --- | --- |
| Guard denies static application bundle | 404 | `a6d15d743f2b0386-JNB` |
| Customer reservation | 201 | `a6d15d9299808e71-JNB` |
| Desktop bearer lookup in the scoped register | 200 | `a6d15d9b78570386-JNB` |
| Customer sees the returned booking | 200 | `a6d15da5ebec8e71-JNB` |
| Administrator reporting reflects the return | 200 | `a6d15da86e080386-JNB` |
| Preview health after routing was restored | 404 | `a6d15ebf6a090cfc-JNB` |

## Proposed portfolio links

The web portfolio release is ready for an owner decision on these two entry pages. Both use the existing Cloudflare Free Worker and fictional data.

| Portfolio entry | Proposed URL |
| --- | --- |
| Customer catalogue and rental journey | `https://rentinmotion-connected.sonkheshongwe.workers.dev/` |
| Rental desk and operations demo | `https://rentinmotion-connected.sonkheshongwe.workers.dev/desk` |

After release approval, verify both public links with fresh read-only demo sessions and close P7 only with recorded public evidence. The Windows installer has its own redistribution gate and the feature branch has its own promotion gate. [Implementation contract](IMPLEMENTATION.md#acceptance-roadmap-extension-only)
