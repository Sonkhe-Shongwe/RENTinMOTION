# Macro 3 Windows and administrator parity checkpoint

**2026-12-17 · 80/100 accepted · +10 points.** Macro 3 has earned 10 of its 25 points. P6 earned 10/10 from the verified local installer and update. P5 has an implemented connected workspace and verified cross-client workflows. Owner visual acceptance is pending for P5. P7 remains pending. [Extension register](STATE.json)

Application and installer source `667f8a433f8f65684fbb4bf888d60f77ed472a61`. The comparison is the owner-accepted web administrator at `e3fd4ad9f132e878c8384aa40dce3b2368ebce5d`. The v1 desktop baseline remains at `814953020ca3dec095f0477c852eb50ad9377a43`. The offline window, domain source and showcase assets are unchanged by this package. [Macro 2 acceptance and web reference](MACRO_2.md#p3-rental-desk)

## P5 connected Windows and visual parity

- Connected Windows provides Overview, Analytics, Bookings and Fleet. The administrator can select a report period and chart measure, open filtered booking records from charts, metrics and queues, rank vehicles, filter to available vehicles with no pickups, and change listings and rates. Staff retain booking actions and catalogue access subject to the shared server permissions. The explicit Connected launch uses the Worker, while the existing offline launches keep their local behaviour. [Runbook](WINDOWS.md)
- The native Qt Quick workspace and the web share Worker-calculated contract values, vehicle-days, availability, alert cohorts and chart intervals. Booked and returned amounts are contract figures. The dataset has no payments, costs or profit. The web read-only demo remains browser-based. The permanent acceptance criteria require functional and rendered evaluation on both administrator platforms. [Reporting contract](IMPLEMENTATION.md#administrator-reporting) · [Design standard](../design/RENTINMOTION_DESIGN_SYSTEM.md#visual-acceptance)
- On Windows 11 Pro x64 with Qt 6.10.2 MinGW, CMake/Ninja Release and Node.js 24.22.0, `node scripts/test-native-connected.mjs <exe> [capture.png]` passed against the build and again against the installed 2.0.2 executable. The disposable Worker/D1 test created a Kia reservation via the customer API, verified the native KPIs and overdue queue, drilled from the native chart to the same booking, searched by reference, checked out and returned in the native client, edited the fleet rate and read both writes from the web API. The script also verified the rental agent workspace and sign-out. Test records and review keys were generated locally.
- `npm run typecheck` and `npm test` passed all 11 web checks. In Chromium at the local `/desk`, the synthetic dashboard rendered R 16,170.00 booked value, R 12,100.00 returned value and one overdue return. The Utilisation interval opened the Bookings register with its recorded-use filter and dates 16–17 December. The native synthetic capture includes the additional R 310.00 reservation from the end-to-end test.
- Automatic connected-platform CI passed type checking and the web suite on Ubuntu 24.04 at `40cff16dc87b6b7b8d01cf85c80d0e6a3883ea60`. [GitHub Actions run](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50071891709)
- The targeted installed offline tests and SQLite restart checks passed. On the Windows Qt 6.10.2 kit, `ctest --test-dir build/connected-win --output-on-failure --parallel 1` with `QT_QPA_PLATFORM=windows`, `QT_QUICK_BACKEND=software` and `QT_FORCE_STDERR_LOGGING=1` passed 151 of 153 checks in 309.50 seconds. The wide and compact `rental_studio_p4_accessibility` tests failed on the legacy offline `fleetGalleryToggle` checked state. Standalone `--p4-a11y-smoke` and `--p4-a11y-smoke --compact` reproduced exit 271 with a visible window and passed with a hidden window in both the earlier 2.0.0 package and installed 2.0.2. The legacy QML and test assertions remain unchanged. Full log `build/macro3/parity-ctest.log`, SHA-256 `e96b18c7c02a8a6e815e9f7144db703efdee75004c72a16393a181ee00cfc89d`.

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

## Desktop parity refinement for P5 review

**Windows 2.0.3 · 80/100 accepted · +0 points.** The replacement P5 review candidate is `d3e8f885e66a8622dc683d0228c1d6e5e7251887`. Macro 3 has earned 10 of 25 points. The existing P6 acceptance carries forward. P5 awaits owner visual acceptance. The approved v1 release remains pinned at `814953020ca3dec095f0477c852eb50ad9377a43`.

- The accepted web desk guided the connected Windows navigation rail, page hierarchy, executive cards, chart scales and selection, queue and booking inspector. Compact Windows uses the same keyboard-addressable navigation as an icon rail. The original offline Overview still surfaces local vehicle availability and return actions. Its new Analytics workspace reuses the connected chart, KPI and queue components with the local C++ snapshots and links to the scoped Rentals or Fleet register. The local dataset supports contract values, rental starts and return queues. Connected reporting supplies recorded utilisation. [Windows runbook](WINDOWS.md) · [Web benchmark](MACRO_2.md#p3-rental-desk)
- On Windows 11 Pro x64 with Qt 6.10.2 and software rendering, the installed `--offline-parity-smoke` opened Overview, Analytics and Fleet with the local Worker stopped. It opened the selected chart interval in Rentals and verified the fictional input fixture bytes. The installed `node scripts/test-native-connected.mjs <exe> [capture.png]` verified `R 16,480.00` booked value, the overdue queue, chart and booking filter, agent isolation, check-out, return, an administrator rate change and the same committed records in the web API. Local `npm run typecheck` and `npm test` passed all 11 web checks.
- `ctest --test-dir build/connected-win --output-on-failure --parallel 1` passed **153/153** in 321.38 seconds with `QT_QPA_PLATFORM=windows`, `QT_QUICK_BACKEND=software` and `QT_FORCE_STDERR_LOGGING=1`. Native navigation and segmented controls now expose the selected state through their checked properties. Both previously failing wide and compact accessibility tests passed with visible windows and the original assertions. Full log `build/macro3/refinement-ctest.log`, SHA-256 `a5e056a19748ed91912084bc60fc124c0d558d1899de60946a29a86f4f4c5843`.
- `Test-RENTinMOTION-Update.ps1` installed 2.0.2 in an isolated Windows profile, detected 2.0.3, rejected corrupt update bytes, and preserved SQLite through update, write and rollback. The verified local archives are `c5a20bb4088298685ea71d9a2c33fb4baf1cb56bd7e308e3b7fca72f5076d4c5` for 2.0.2 and `4dc2c37d2bfc43a0c91ac40ef3279433cbfea1c4fb136c3f1cd2cfcc10fb796f` for 2.0.3. The isolated rehearsal is in `build/macro3/refinement-update-verification/`. Verification used the existing workstation and local builds at R0.

### Installed Windows 2.0.3 review captures

All captures are from the installed Qt Quick application in a visible Windows session using fictional records. The connected overview and compact analytics were compared with the accepted web layout and the offline overview was compared with the released native layout.

| Capture | Size | SHA-256 |
| --- | --- | --- |
| [Connected overview](media/windows-v203-connected-overview.png) | 1280 × 840 | `876e563d14998d4684dc96f1be46d34707d6769c3ec6abea542a8e667e9e51e3` |
| [Connected compact analytics](media/windows-v203-connected-compact.png) | 650 × 820 | `7fea9339bc809ed904f8c41d7fe21a1b104e6eb7b269e2a434babe414686b45d` |
| [Connected booking drill-down](media/windows-v203-connected-bookings.png) | 1280 × 840 | `7b888740e4e6e3dbfc2df3a9388feb82d859d18901b01ea8125127a7915863c8` |
| [Offline overview](media/windows-v203-offline-overview.png) | 1280 × 820 | `c548641d1a66f51003a9773d409b153b5dd5e674eef74f6516d5b2ff80cb9293` |
| [Offline analytics](media/windows-v203-offline-analytics.png) | 1280 × 820 | `ee72bae0558e7f5fb7a5fa7930022cefdb48bea124fa776c8309012df79af650` |

## Owner acceptance and Macro 3 closure

**2026-12-20 · 95/100 accepted · +15 points.** The owner accepted both the connected and offline desktop experiences for P5 at review checkpoint `ed7e1852294fc64db93b00800535598709a59c8c`. P5 earned 15/15 and P6 retained 10/10. Macro 3 is complete at 25/25. The owner authorised P7 under the existing release gates and strict R0. [Installed Windows evidence](#desktop-parity-refinement-for-p5-review) · [Extension register](STATE.json)
