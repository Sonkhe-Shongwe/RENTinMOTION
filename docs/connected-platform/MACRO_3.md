# Macro 3 Windows and administrator parity checkpoint

**2026-12-17 · 80/100 accepted · +10 points.** Macro 3 has earned 10 of its 25 points. P6 earned 10/10 from the verified local installer and update. P5 has an implemented connected workspace and verified cross-client workflows. Owner visual acceptance is pending for P5. P7 remains pending. [Extension register](STATE.json)

Application and installer source `667f8a433f8f65684fbb4bf888d60f77ed472a61`. The comparison is the owner-accepted web administrator at `e3fd4ad9f132e878c8384aa40dce3b2368ebce5d`. The v1 desktop baseline remains at `814953020ca3dec095f0477c852eb50ad9377a43`. The offline window, domain source and showcase assets are unchanged by this package. [Macro 2 acceptance and web reference](MACRO_2.md#p3-rental-desk)

## P5 connected Windows and visual parity

- Connected Windows provides Overview, Analytics, Bookings and Fleet. The administrator can select a report period and chart measure, open filtered booking records from charts, metrics and queues, rank vehicles, filter to available vehicles with no pickups, and change listings and rates. Staff retain booking actions and catalogue access subject to the shared server permissions. The explicit Connected launch uses the Worker, while the existing offline launches keep their local behaviour. [Runbook](WINDOWS.md)
- The native Qt Quick workspace and the web share Worker-calculated contract values, vehicle-days, availability, alert cohorts and chart intervals. Booked and returned amounts are contract figures. The dataset has no payments, costs or profit. The web read-only demo remains browser-based. The permanent acceptance criteria require functional and rendered evaluation on both administrator platforms. [Reporting contract](IMPLEMENTATION.md#administrator-reporting) · [Design standard](../design/RENTINMOTION_DESIGN_SYSTEM.md#visual-acceptance)
- On Windows 11 Pro x64 with Qt 6.10.2 MinGW, CMake/Ninja Release and Node.js 24.22.0, `node scripts/test-native-connected.mjs <exe> [capture.png]` passed against the build and again against the installed 2.0.2 executable. The disposable Worker/D1 test created a Kia reservation via the customer API, verified the native KPIs and overdue queue, drilled from the native chart to the same booking, searched by reference, checked out and returned in the native client, edited the fleet rate and read both writes from the web API. The script also verified the rental agent workspace and sign-out. Test records and review keys were generated locally.
- `npm run typecheck` and `npm test` passed all 11 web checks. In Chromium at the local `/desk`, the synthetic dashboard rendered R 16,170.00 booked value, R 12,100.00 returned value and one overdue return. The Utilisation interval opened the Bookings register with its recorded-use filter and dates 16–17 December. The native synthetic capture includes the additional R 310.00 reservation from the end-to-end test.
- The targeted installed offline tests and SQLite restart checks passed. The full Windows regression run is in progress in the local checkout. This checkpoint awards no P5 points.

### Windows review captures

These images come from the actual Qt Quick window with disposable synthetic D1 records. Review compared the graphite shell, native controls, KPI cards, chart selection, queues and compact layout with the accepted web and desktop references. The compact screenshot shows the top of the scrollable analytics surface.

| Capture | Size | SHA-256 |
| --- | --- | --- |
| [Windows fleet overview](media/windows-admin-overview.png) | 1680 × 1061 | `d48f426b41a226dee312159cc670a8528e934674933b48fbb160b43c9ae18e6d` |
| [Windows rental analytics, compact](media/windows-admin-analytics-compact.png) | 650 × 730 | `2b5e38d8e96ab9698aba81e9d0fcbb5f94c1b19af3c0927b3603855cc53f053b` |

## P6 local installation and update

- `Test-RENTinMOTION-Update.ps1 -InitialFeed build/macro3/feed-2.0.0 -UpdateFeed build/macro3/feed-2.0.2-review -OutputDirectory build/macro3/parity-update-verification` passed on Windows PowerShell 5.1. It installed 2.0.0, read the compiled version, seeded a fictional schema-v3 SQLite profile, detected 2.0.2, rejected a corrupted archive, kept the active version and DB bytes intact, applied the verified update, posted SQLite changes in 2.0.2, rolled back to 2.0.0 and reopened those same records. The connected smoke then ran the installed 2.0.2 payload using its packaged Qt runtime.
- The exact local archive hashes were `e57e16bd112aafb042de0443b0d965d5f3d2a8fdbbd30c5e805519a0f33fdcc5` for the earlier 2.0.0 rehearsal build and `c5a20bb4088298685ea71d9a2c33fb4baf1cb56bd7e308e3b7fca72f5076d4c5` for the 2.0.2 checkpoint. The 2.0.0 input was built from earlier unpublished Macro 3 work. The retained local feed and verification directory are under `build/macro3/`. [Build and reproduce the Windows rehearsal](WINDOWS.md#install-and-maintain)
- Evidence is from the existing workstation with installed Windows components. `windeployqt` reported a DirectX shader compiler warning. The verified runs used Qt Quick software rendering. Clean-machine packaging, public binary distribution and a hosted Macro 3 deployment remain outside this checkpoint. Additional spend was R0.
