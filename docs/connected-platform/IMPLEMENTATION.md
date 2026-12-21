# RENTinMOTION 2.0 | Connected platform implementation contract

Revision 4, 2026-12-21. The owner approved the Cloudflare-only connected rental experience and bidirectional administrator parity. The application represents a fictional rental company using synthetic data. The [production release record](RELEASE.md) records the authorized promotion and deployment.

The canonical repository is Sonkhe-Shongwe/RENTinMOTION. The accepted extension was developed on `feature/connected-platform` and promoted to `main` under DEC-057. Preserve desktop release baseline `814953020ca3dec095f0477c852eb50ad9377a43`, verified native application source `35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df`, all v1 evidence, offline SQLite mode and the local package. Existing v1 acceptance remains 100/100. The extension has its own [acceptance register](STATE.json). Future promotions and public releases require owner approval. Windows installer redistribution requires separate approval. The earlier Next.js/Neon/Vercel proposal is preserved at `d7d067550fe669cb5f1ce65b49ca2a2655541813`.

## Product and architecture

Rental teams use the installed Windows application or the web rental desk. Customers browse a sample fleet, obtain quotes and use authorized accounts to reserve vehicles and view their bookings. Staff manage the fleet, reservations, check-out and returns. Windows Connected and the web desk use the same committed online reservations. Windows Offline retains independent local SQLite data. Automatic offline-to-cloud sync is out of scope. Validate desktop version detection, updates and rollback through the local feed. Both public web experiences offer read-only access to fictional records without installation.

- Existing C++17/Qt Quick/QML/CMake desktop retained.
- One React/TypeScript/Vite web application under web/. The [unified RENTinMOTION design system](../design/RENTINMOTION_DESIGN_SYSTEM.md) applies to the customer experience, rental desk and authentication. Adapt navigation, density and layout to each role and viewport.
- Cloudflare Workers serves static assets and same-origin API; Cloudflare D1 (SQLite-compatible) is the authoritative connected-mode database. Wrangler local development/emulation first. Use native bindings, not externally hosted database credentials. Use versioned SQL migrations and synthetic seed data. One provider, one app deployment, one repository, free workers.dev address and HTTPS. No Neon, Vercel, paid domain, separate backend hosting or mandatory extra services.
- Authentication is a P0 feasibility gate, not assumed built-in. Evaluate a maintained, Workers-compatible auth/session approach (including safe demo entry if useful); do not implement custom password cryptography, weaken password hashing, or use client-side role selection as authorization. If password auth cannot meet Free CPU constraints, use a maintained compatible alternative that preserves actual authentication, server-authorized roles and desktop login, subject to owner scope approval if material. No paid identity provider or email service. Verify actual hosted behavior before accepting the gate. Distinguish local emulation from real hosted CPU and platform limits.
- Server-side role and ownership enforcement for administrator, rental agent and customer. Safe scoped synthetic demo sessions, bounded writes, expiry/reset, no real privileged accounts or data. Preserve transactional availability/booking conflict prevention. No direct cloud DB access from desktop. Use HTTPS API and appropriate session/token storage. Real payments and enterprise multi-tenancy and compliance remain outside the portfolio scope.
- Strict R0 additional expenditure: no paid plans, automatic paid trials/upgrades, billing-required resources, purchased Codex credits or paid APIs. Verify actual account tier, resource limits, terms, and applicable free authentication/runtime behavior before provisioning or public deployment. Stop any cost-bearing action. User authorizes free Cloudflare login when needed; do not request or expose credentials in chat/logs/source. Use ignored local environment files, placeholders and provider secret management. The [production release record](RELEASE.md) records the verified plan and deployment. Local work must not wait for cloud sign-in unless essential.

## Acceptance roadmap (extension only)

| Phase | Weight | Acceptance |
|---|---:|---|
| P0 | 5 | Preserve v1; inspect native boundaries and tooling; confirm Cloudflare Free eligibility, local Worker/D1 operation, actual hosted authentication feasibility including CPU limits, and assess Windows runtime redistribution/installer feasibility early. Record concrete limitations, no unsupported claims. |
| P1 | 15 | Running Worker/API and D1 schema, migrations, seed catalogue, real query/health proof in local emulation and hosted D1 preview when authorized; focused tests. |
| P2 | 15 | Genuine login/logout and sessions, administrator/agent/customer authorization, record isolation, safe demo entry, positive and negative tests; demonstrate authentication works within free hosting constraints. |
| P3 | 15 | Royal Graphite administrator workspace with an executive overview, traceable analytics, operational queues, and responsive fleet and booking management including rental and return operations. |
| P4 | 20 | Responsive customer website within the unified design system: browsing, quotes, reservations, own booking history and cancellation as allowed; concurrent booking conflict prevention; end-to-end lifecycle. |
| P5 | 15 | Connected Windows mode authenticates through the shared API and preserves offline operation. Verify dashboard, interactive reporting, fleet and booking operations against the accepted web administrator flows. Match reporting values, scoped drill-downs, records and committed writes across clients. Record wide and compact native evidence, native regressions and owner visual acceptance. |
| P6 | 10 | Local Windows installer, version management, update detection and verified update workflow that preserves data, with integrity/migration/rollback safeguards; demonstrate actual installation and update if in scope. Public binary distribution gated by redistribution clearance and separate approval. Do not claim silent/automatic installation unless implemented and tested. |
| P7 | 5 | Final free hosted demonstration with fresh sessions, role isolation, integrated rental lifecycle, verified desktop evidence, visual acceptance and approved portfolio links. No production claims. |

Weights total 100; award only complete evidence-backed phase acceptance. If any required evidence is unavailable, report the phase pending/blocked, not accepted. The earlier v1 register is unchanged.

Visual consistency is required for acceptance of every changed UI surface. Review rendered role workflows and authentication states against the accepted desktop references using the [design acceptance criteria](../design/RENTINMOTION_DESIGN_SYSTEM.md#visual-acceptance).

### Administrator reporting

- The overview and analytics expose workspace-scoped D1 reporting to administrators. The existing read-only operations demo can see reporting for its synthetic workspace. The rental agent and customer role permissions and the legacy API contracts remain in force.
- The 7-, 30- and 90-day reporting windows use South African civil dates and include the current day. Booking and value trends are grouped by scheduled pickup. Booked value uses the stored daily rate multiplied by contracted days for non-cancelled bookings. Returned value uses the same contract basis for returned bookings. Payment, tax, cost and profit data are unavailable.
- Recorded utilisation divides distinct vehicle-days with a recorded checkout/return interval by registered vehicles multiplied by calendar days. The fleet membership denominator reflects the current register because historical listing data is unavailable. Same-day handovers on one vehicle contribute at most one occupied day.
- Availability means listed with neither an active rental nor a reservation covering today. Queue rules use the booking status and due or pickup date. Contextual guidance must point to a real record or data-derived register filter. Preserve the source period, vehicle, and status when drilling from a chart or KPI. Synthetic demonstration records must be labelled.
- The existing Worker returns the shared KPIs, chart intervals, recorded utilisation, vehicle statistics and action cohorts used by both administrators. Web and Windows support Overview, Analytics, Fleet and Bookings, the three report periods, the four trend measures and actionable queues. Booking filters, sorting, pagination and mutations use the same server endpoints. Both administrators can select, sort and filter vehicles, drill to their bookings and change the listing or rate.
- Future administrator changes in either client require corresponding implementation and rendered workflow review in the other. Evaluate applicable improvements in offline Windows, too. Offline reporting uses the native rental and vehicle snapshots, local dates, stored contract totals, and overdue and due-today queues. Its chart filters the local Rentals register. Recorded utilisation and cloud booking queues require connected data. Preserve offline operations and the published v1 release. Record platform or data constraints and obtain owner approval for intentional deferrals. [Design acceptance criteria](../design/RENTINMOTION_DESIGN_SYSTEM.md#visual-acceptance)

### Windows connected mode and maintenance

- The default desktop keeps the accepted offline behaviour. The explicit `--connected` launch opens the staff rental desk and uses the same workspace-scoped Worker operations as the website. It has separate session state and does not open local SQLite. Connected service origins use HTTPS. Plain HTTP is restricted to `127.0.0.1` for local review. Generated access keys are used for sign-in and bearer sessions stay in memory.
- Local Windows release folders contain an installer, a version manifest and a Qt payload. Installation and updates validate the archive and its files before atomically switching a per-user version pointer. The prior payload stays available for rollback. The supported offline SQLite schema for this release channel is v3. Changes to that schema require a separately verified migration and rollback plan.
- Verify installation, version detection, a rejected corrupted update, a successful update, and rollback with separate compiled versions and an isolated existing SQLite workspace. Keep the verification builds and installers local under the existing redistribution boundary.

## Four macro implementation packages

This section records the original feature-branch execution plan. All four packages are accepted in the connected platform state.

| Macro | Phases | Target cumulative acceptance | Concrete outcome |
|---|---|---:|---|
| 1 | P0, P1, P2 | 35% | Running foundation, database, shared API and authentication |
| 2 | P3, P4 | 70% | Both functional web experiences |
| 3 | P5, P6 | 95% | Connected Windows administrator parity and maintainable local installation |
| 4 | P7 | 100% | Integrated, published portfolio demo |

Codex is primary local implementer, ChatGPT architect/reviewer; Antigravity optional for visual review only. No parallel agents writing same files. Use existing RIM-LDW checkout and Git synchronization. Avoid manual downloads, unnecessary setup, repeated full native builds and duplicate audits. Reuse catalogue, assets, business rules, tests and design. Implement coherent vertical slices, run focused tests and required regressions; no weakening acceptance. Respect RAPID, LDW and existing approval boundaries. No manual CI dispatch or paid resources. Feature branch only, non-force commits/pushes. One concise evidence record per macro or real blocker; update STATE.json, record exact command/environment/outcome, accepted weights, limitations and next action. No extra docs merely for ceremony. Owner visual approval and release gates remain binding.

## First authorized macro: P0 + P1 + P2

1. Verify current main and feature branch, local work and the separate extension state; inspect only relevant native domain/quote/availability, catalogue, assets, schema and approved design.
2. Reuse installed Node/npm if compatible; otherwise choose supported free prerequisites with minimal downloads. Set up React/Vite/TypeScript and Worker static assets/API with local Wrangler/D1; create migrations, seed, health/catalogue routes. Verify local behavior, typecheck, build, focused tests.
3. Test a secure maintained authentication/session approach early against Worker constraints, implement role and ownership checks, demo isolation and negative tests. Use local emulation first; do not infer real hosted CPU behavior from it.
4. When local software is demonstrable, verify free account tier, limits and terms. If authorized sign-in is missing, request only the specific browser authorization/account action; continue unblocked local implementation. After verified R0 access and permitted bounded preview, run real D1 and hosted auth checks. No final public publication in Macro 1.
5. Report evidence and actual accepted points; target 35%, not guaranteed. If hosted proof is missing, retain pending phases as appropriate and report local progress separately. Do not substitute Neon/Vercel or weaken auth to finish. If free limits prevent safe authentication, stop affected work and propose bounded R0 alternatives with tradeoffs.
6. Do not alter native source prematurely, implement later macros ahead of their gates, merge main, or distribute binaries. Continue within Macro 1 without unnecessary pauses.

## Continuation

Use [START_HERE](../../START_HERE.md) and [AGENTS](../../AGENTS.md) at live `main`, then this contract and [STATE.json](STATE.json). Follow the current state for any newly authorized work and preserve the approved release.
