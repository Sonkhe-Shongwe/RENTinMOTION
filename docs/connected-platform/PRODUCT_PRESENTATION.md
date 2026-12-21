# RENTinMOTION | Product presentation verification

Verified 2026-12-21.

Historical evidence for the promotion candidate. See the [production release record](RELEASE.md) for the owner-approved promotion and active deployment.

The promotion candidate presents the customer portal, rental desk and Windows workspaces as one rental management product. The public entry points disclose fictional records and read-only access. The Windows sidebar identifies the sample data and explains whether changes are retained. Photography remains labelled as model reference imagery. The product describes booked and returned amounts as contract values and does not claim live rental operations or collected payments.

The [product README](../../README.md) leads with capabilities, architecture, installation, data integrity and verification. The [web and API reference](../../web/README.md) and [Windows setup guide](WINDOWS.md) describe the respective operating workflows. [Macro 4](MACRO_4.md) retains the public release and P7 evidence.

## Candidate and release boundaries

Windows `2.0.4` and the candidate web application use product source [`5cbe3203c87c`](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/5cbe3203c87c0044e23285cf0fe0b8f328be9074) on `feature/connected-platform`. Its web tree matches [`3e68359872e2`](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/3e68359872e20bd06fb05aed30c6b7b12278355f), the revision covered by hosted verification. The connected extension has 100 of 100 accepted points and Macro 4 has 5 of 5. This checkpoint adds 0 points. The approved desktop baseline remains pinned in the [extension state](STATE.json).

The live Cloudflare Free Worker remains on the [approved P7 deployment](MACRO_4.md#public-release-and-p7-acceptance). The presentation changes and D1 migration were verified locally. Applying them to the live service is outside this feature-branch checkpoint. The Windows package was built into an ignored local feed. Total additional expenditure was R0. Promotion to `main` and public redistribution of Windows binaries remain separate owner decisions.

## Observed verification

| Surface | Evidence |
| --- | --- |
| Customer portal and account access | In Chrome against local Worker/D1, the signed-out catalogue disclosed fictional vehicles beside the quote form. The public account opened as Ari Mokoena with read-only access. It showed booking `D-1001` and excluded the other customer's `D-1002`. A two-day Kia Picanto quote returned R 620.00. The customer session was signed out. |
| Web rental desk and staff sign-in | The signed-out entry displayed the public access disclosure beside staff sign-in. The public desk rendered the booked-value chart and 22.8% recorded utilisation. The overdue queue opened the Suzuki Swift record `D-A011` for fictional customer Leo Maseko. The public staff session was signed out. |
| Browser and API regressions | Node.js 24.22.0. `npm run typecheck` and `npm test` passed all 11 web checks, covering session revocation, role and record isolation, read-only access, reporting, booking conflicts and the rental lifecycle. An in-memory upgrade from migration 0005 through 0006 preserved all 7 account identities and 21 existing booking records while updating the five scoped display names. [Automatic GitHub Actions run](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50763102049) |
| Windows Connected | The installed staff sign-in was reviewed on screen with the service address label and empty credentials. `node scripts/test-native-connected.mjs <installed-exe> [capture.png]` verified shared reporting, chart and booking drill-down, staff role separation, check-out and return, rate editing, and the same committed records through the web API. The smoke used disposable Worker/D1 records. |
| Windows Offline | The installed `--offline-parity-smoke` verified Overview, Fleet, local Analytics and interval drill-down into Rentals without using the rental service. The Windows update rehearsal opened and wrote to a persistent SQLite profile with the packaged application. |
| Windows setup and updates | On Windows 11 Pro x64 with Qt 6.10.2 MinGW and Windows PowerShell 5.1, `Test-RENTinMOTION-Update.ps1` installed 2.0.3, detected and applied 2.0.4, rejected a corrupted payload, and verified the same persistent SQLite records after rollback. The bundled setup and management scripts matched the checked-in files. The isolated installation skipped Start menu creation. |

The local archive `RENTinMOTION-2.0.4.zip` has SHA-256 `5653068af0f4309ee4cdaf17f28e5b14bfb9f9eff86c3f2c7c95111e13bf5ca1`. It is retained under `build/macro3/feed-2.0.4-product/`.

The draft's full native sweep passed 149 of 153 tests. The four failures involved the revised sample notices and the identity of the offline seed file. The candidate restores both disclosures and the approved seed bytes. A 13-test focused run verified the restored seed identity, native SQLite restart, persistence commands, catalogue and booking flow. The final wording correction passed disposable startup and both shell layouts in a separate three-test run. Fictional connected names are managed by the Worker migration.

## Windows visual evidence

The captures show the installed Windows 2.0.4 application using fictional records in the Royal Graphite interface.

| Capture | SHA-256 |
| --- | --- |
| [Connected fleet overview](media/product-windows-connected-overview.png) | `2e43fb6ab22ab4adb1a3457c2701f25877f557ac0beac3817d23e3e16a3f9b2d` |
| [Connected rental analytics, compact](media/product-windows-connected-analytics.png) | `ccb5f97e0aa474820b9ef3758b70cec2c48b7414465f2ec562d0c45a8b466db5` |
| [Offline fleet overview](media/product-windows-offline-overview.png) | `96ec3d4051a6aec40ef262e2dbd405b83fe47d2515883c97edcbf02a64f9a409` |
| [Offline rental analytics](media/product-windows-offline-analytics.png) | `c08aebb145ef5c18cc1b595d39f2fb77a6c7d02c12f993bc3a15ee6cdacd0cd1` |
