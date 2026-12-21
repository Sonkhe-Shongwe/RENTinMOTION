# Macro 4 portfolio release verification

Historical evidence for the initial P7 publication. See the [production release record](RELEASE.md) for the active deployment.

**2026-12-21 · 100/100 accepted · +5 points in Macro 4.** P7 earned 5/5 after the owner approved publication of both Cloudflare Workers URLs and the released demo journeys passed verification. [Public release evidence](#public-release-and-p7-acceptance) · [P5 acceptance](MACRO_3.md#owner-acceptance-and-macro-3-closure) · [Extension register](STATE.json)

## Guarded hosted verification

The 2026-12-20 guarded Preview brought the project to the web release gate at 95/100 accepted. [Preview checkpoint](https://github.com/Sonkhe-Shongwe/RENTinMOTION/blob/985ba3891cfe08313cca5547afc299b9f5af5814/docs/connected-platform/MACRO_4.md)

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

## Public release and P7 acceptance

The owner approved public access to the customer and rental desk URLs on 2026-12-21 under strict R0. The release uses fictional records and read-only demo sessions. Installer redistribution and promotion to `main` each require separate owner approval. [Implementation contract](IMPLEMENTATION.md#acceptance-roadmap-extension-only)

| Portfolio entry | Published URL |
| --- | --- |
| Customer catalogue and rental journey | [Customer experience](https://rentinmotion-connected.sonkheshongwe.workers.dev/) |
| Rental desk and operations demo | [Rental desk experience](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) |

- Deployed source `985ba3891cfe08313cca5547afc299b9f5af5814` as Worker version `5b9d1c29-3494-4cac-b950-aac92cf93000` using `wrangler deploy --config .wrangler/p7-public-release.jsonc`. The local config uses the tested Worker entry point, the existing synthetic D1 database, `workers_dev: true` and `preview_urls: false`. The dashboard confirmed the approved public route was on and preview routing was off. No custom domain was configured and no migrations were pending. Workers Free was the active $0 plan. Additional spend was R0. [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/) · [Route configuration](https://developers.cloudflare.com/workers/configuration/wrangler/)
- `npm run typecheck` and `npm test` passed all 11 checks before deployment on Windows 11 Pro with Node.js 24.22.0 and Wrangler 4.174.0. `node .wrangler/p7-verify-public.mjs` matched all **35** expected responses on the public host. It checked both entry pages, the Vite bundle, D1 health, a quote, read-only enforcement for both demo roles, review authentication, customer ownership, administrator and rental-agent separation, and revocation of all five API verification sessions. The local verification log SHA-256 is `1a4fd34f820d1f359799067525c7888eb704f420cdbdf1e0a555160a005d01ab`.
- Chrome verified that a fresh customer demo displayed booking `D-1001` and a two-day Kia Picanto quote of R 620.00. A fresh rental desk demo rendered the synthetic dashboard and opened **Recorded rental use** with dates 20–21 December and the matching overdue Suzuki Swift booking. Both browser sessions signed out. D1 contained 19 demo bookings and three synthetic review bookings before and after the release checks. The final read found zero sessions.

| Public verification request | HTTP result | Cloudflare Ray ID |
| --- | --- | --- |
| Customer entry page | 200 | `a6d57e012a07b6dc-JNB` |
| Rental desk entry page | 200 | `a6d57e03491ef17a-JNB` |
| Customer demo quote | 200 | `a6d57e1b5e19f17a-JNB` |
| Customer demo reservation denied | 403 | `a6d57e1e2875f17a-JNB` |
| Operations demo return denied | 403 | `a6d57e1fb9aef17a-JNB` |
| Rental agent denied administrator analytics | 403 | `a6d57e2eba2121e0-JNB` |
