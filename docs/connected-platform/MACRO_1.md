# Macro 1 acceptance evidence

**2026-12-16 · 35/100 accepted · +35 points.** P0 5/5, P1 15/15, P2 15/15. Verified application commit `60efdba96f68a43aded28acd3d266a5a215c31e9`. The next package is P3 and P4, targeting 70 cumulative points.

## P0 feasibility

- Live `main` was `814953020ca3dec095f0477c852eb50ad9377a43`. The feature checkout started at `f278171537b7c50d028091929368da18573413e0` with no unpublished work. A Git tree comparison covered the existing C++ and QML sources, SQLite mode, fixtures, packaging scripts, workflows and v1 acceptance records. The desktop baseline remains 100/100. The existing native application and package were preserved.
- The intended account showed Workers Free as the active $0 plan. Cloudflare documented 100,000 Worker requests per day, 10 ms CPU per request, and D1 allowances of 5 million rows read and 100,000 written per day, with 10 databases and 5 GB total storage. The preview used an existing `workers.dev` subdomain, one Worker and one dedicated synthetic D1 database. No paid product, billing change or custom domain was used. [Workers limits](https://developers.cloudflare.com/workers/platform/limits/) · [D1 pricing](https://developers.cloudflare.com/d1/platform/pricing/) · [Cloudflare terms](https://www.cloudflare.com/terms/)
- The scrypt candidate at `9af2c0b980a7fedba0a2fc7b8477cdaf010660a4` completed HTTPS requests in Preview, but Cloudflare recorded 179–259 ms CPU across eight password verifications. Successful HTTP responses alone did not establish Free-plan feasibility. On 2026-12-16 the owner approved generated access keys for synthetic review accounts. The accepted implementation generates 256-bit keys, verifies their digests through Workers' `node:crypto`, and keeps server-side role assignment and revocable sessions. It accepts no human-chosen passwords. Cloudflare reported 0–3 ms CPU across 35 API invocations visible in the logs for the immutable access-key Preview deployment. Workers Logs rounds CPU down to whole milliseconds. [Workers CPU accounting](https://developers.cloudflare.com/workers/platform/limits/#cpu-time) · [Invocation log fields](https://developers.cloudflare.com/workers/observability/logs/workers-logs/#invocation-log-fields)
- Windows has Qt 6.10.2 MinGW, `windeployqt` 6.10.2 and CMake 3.30.5. The source-pinned v1 package provides a viable payload and existing verification process for an R0 per-user NSIS installer in P6. Native source was inspected at the quote, availability and fictional SQLite repository boundaries. The native application was not rebuilt as part of Macro 1. The installer has not been built or tested, and redistribution requires separate approval and runtime notice and licensing review. [Existing local distribution evidence](../engineering/ROYAL_GRAPHITE_DISTRIBUTION_VERIFIED_239.json) · [Qt deployment](https://doc.qt.io/qt-6.10/windows-deployment.html) · [NSIS](https://nsis.sourceforge.io/Docs/Chapter1.html)

## P1 Worker and D1

- The Vite bundle, Worker, `/api/health` and `/api/catalogue` ran locally with real queries against Wrangler's emulated D1. The seed uses six matched desktop catalogue entries with integer ZAR minor units and verified source records. SQLite rejected one of two concurrent overlapping inserts, rejected reactivation of a conflicting booking and rejected a cross-workspace foreign key. Adjacent date ranges were accepted.
- `wrangler d1 migrations apply DB --remote --config wrangler.preview.jsonc` applied all three migrations to `rentinmotion-macro1-preview`. Migration 0003 preserved all four bookings and four review identities and revoked the synthetic password credentials and review sessions. `wrangler d1 execute DB --remote --config wrangler.preview.jsonc` queried the hosted primary and measured six vehicles, four bookings, seven accounts and zero active sessions after the tests. The guarded HTTPS Preview also returned six vehicles through both the health and catalogue routes.

## P2 authentication and isolation

- Windows 11 x64, Node.js 24.22.0, npm 11.19.1, Vite 8.4.4 and Wrangler 4.174.0. `npm run typecheck` passed and `npm test` built the application and passed all six integration tests. Chrome verified that the local customer demo retained its session through reload, exposed just its own booking, and signed out. The rental desk demo displayed both demo bookings. Automatic Ubuntu CI passed at the verified application commit. [GitHub Actions run](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/49768572543)
- `node scripts/verify-preview.mjs` matched all 46 expected responses against the immutable HTTPS deployment `e7c6673a-2836-471d-8f68-06ce10b59f1f` in Preview `97f7960a9eae4d82aceb15206decf479`. The Preview used a short-lived Cloudflare secret to restrict both static assets and API access. The initial run against the mutable alias returned an unexpected `400`. The immutable deployment URL passed the full run. Tests covered role and workspace separation, both customer records, the desktop bearer path, browser cookie flags, rejection of an incorrect key and a cross-origin request, repeated sign-in, and logout revocation. There were zero CPU-limit errors. The desktop result covers the API contract. Native desktop integration remains P5.

| Hosted evidence | Expected outcome | Cloudflare Ray ID |
| --- | --- | --- |
| D1 health | HTTP 200, six catalogue rows | `a6accd08295814e5-JNB` |
| Administrator browser sign-in | HTTP 200, 3 ms CPU | `a6accd0bee703517-JNB` |
| Rental agent desktop sign-in | HTTP 200, 2 ms CPU | `a6accd156e9a3517-JNB` |
| Ari browser sign-in | HTTP 200, 1 ms CPU | `a6accd217e3a14e5-JNB` |
| Incorrect access key | HTTP 401, 1 ms CPU | `a6accd3aaf0914e5-JNB` |
| Customer demo entry | HTTP 200, 1 ms CPU | `a6accd518ab514e5-JNB` |
| Rental desk demo logout revocation | HTTP 401 on reuse | `a6accd68cb963517-JNB` |

The preview setup required a route-free Worker bootstrap. Cloudflare reported no deployment targets for that version. After verification, the Worker routing API returned `enabled: false` and `previews_enabled: false`. The dedicated synthetic D1 database remains available for authorized follow-on work. Review keys stayed in ignored local files and D1 received their digests. The Preview gate used Cloudflare secret storage.
