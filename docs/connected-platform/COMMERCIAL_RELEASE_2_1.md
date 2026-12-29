# RENTinMOTION | 2.1.0 release candidate

The commercial refinement introduces a graphical Windows installer, makes Local Workspace persistent by default, and refines product terminology and vehicle photography disclosures across Windows and web. Production remains on the [accepted web release](RELEASE.md) and the [public Windows 2.0.4 release](WINDOWS_RELEASE_2_0_4.md). The connected-platform and original desktop acceptance registers remain at 100/100. This candidate earns 0 additional points.

The [automated acceptance suite](AUTOMATED_ACCEPTANCE.md) is the routine candidate regression command. The [release verification record](RELEASE_CLOSURE_2_1.md) identifies the consolidated visual review, private installer rehearsal and remote verification. The [owner acceptance workbook](OWNER_ACCEPTANCE.md) retains previous evidence and routes for targeted manual review.

## Consolidated candidate

| Requirement | Owner review and release evidence |
| --- | --- |
| Connected service | Windows opens Connected Workspace by default and connects to the established HTTPS Worker. Customer and staff portals use their shared origin. A single Worker and D1 own accounts, roles, fleet and booking transitions. The owner review service uses the same application paths against a separate local D1 store. |
| Accounts and access | The web and Windows use password sign-in, private setup and reset links, account creation, roles, activation, session revocation, and self-service display name, email and password changes. Existing enrolled accounts keep their passwords. The trusted operator's first-admin step issues an expiring one-time link. Public sessions remain read-only. [Authentication evidence](ACCOUNT_MANAGEMENT.md) |
| Design and workflows | Fleet Overview brings together current availability, active rentals and actionable handover queues. Analytics compares equal-length periods, shows vehicle contributions and scheduled rental lengths, and links findings to the source records. The [capability matrix](OWNER_ACCEPTANCE.md#capabilities-and-role-boundaries) records the operating differences in Local Workspace. |
| Records | The owner review uses named South African rental scenarios. Fresh Local Workspace ledgers receive the richer rental history. Existing ledgers and user-created records retain their identities and history. Public access and photograph disclosures remain visible at the relevant entry points. |
| Windows distribution | The WiX source targets Program Files and registers through Windows Installer. The optional desktop shortcut opens Connected Workspace, and an explicit Start shortcut opens Local Workspace. The owner authorised private test-only MSI builds and isolated testing. Redistribution requires separate final approval. |

The production [Wrangler configuration](../../web/wrangler.production.jsonc) reuses the approved Worker and D1 IDs, rate limits and public URLs. The configured Durable Object uses SQLite under Workers Free, matching the private hosted pilot. `wrangler deploy --dry-run --config wrangler.production.jsonc` resolves the bundle and bindings locally. The hosted pilot established password feasibility, and full 2.1.0 production migration and deployment still require approval. [Cloudflare Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)

### Candidate verification

The connected analytics report uses scheduled pickup cohorts for booking counts, cancellations and contract value. Returned contract value is grouped by scheduled pickup. Utilisation uses recorded checkout and return activity and the current fleet register for the nominal vehicle-day denominator. The Local Workspace uses dates from its SQLite rental ledger. A same-day local rental counts as one occupied day. Payment receipts and historical fleet inventory are unavailable. Short final chart intervals use equal-length prior intervals. Today's data is provisional and reports identify periods without a prior benchmark.

- On Windows with Qt 6.10.2 and MinGW 13.1, `web/scripts/test-native-connected.mjs` passed using the review executable and disposable D1. It verified browser reservation, Windows handover and return, rate parity, analytics drill-down, administrator and agent boundaries, display name and password enrollment. The Windows smoke harness now opens a normal window so the account register can lay out before inspection.
- A 17-check native pass covered startup, catalogue, fleet photos, keyboard resize and focus, Overview, Recent Contracts, integrated rentals and SQLite commands. The subsequent Windows windowed retest passed keyboard resize and E2 restart, verification of the 131-vehicle and 27-contract fresh Local seed, and older schema migrations. The subsequent account-register layout change was exercised in the connected smoke.
- Web type checking and all 12 tests passed. The suite used disposable D1 and covered bootstrap link storage, authorization, session revocation, reporting, booking changes, and role isolation. The production dry run resolved 23 assets and all bindings. Both public frontends and the live health route returned HTTP 200. The live password options route remains unavailable until an approved deployment.
- At the earlier owner review, WiX source inspection confirmed the Program Files destination, per-machine scope and both explicit Start paths. The product-language MSI still matched its recorded SHA-256. Those historical logs and captures remain in `build/owner-acceptance/rc-review`.

### Release gates

1. The owner approved the consolidated visual evidence for both Windows workspaces and both web experiences. Final candidate approval remains pending. Administrator-assisted password recovery and the operator recovery procedure are documented for this release. [Visual approval and installer preview](RELEASE_CLOSURE_2_1.md#owner-visual-approval-and-installer-preview)
2. The owner PC verified interactive setup through completion and Windows Installer logged elevation consent. The revised private MSI includes the final shortcut labels and retains the verified executable and wizard. Confirm the final distribution package and checksum under the separate redistribution approval. [Installer evidence](RELEASE_CLOSURE_2_1.md#installer-and-production-readiness)
3. Obtain approval for source promotion and production deployment. Confirm the named Cloudflare target, Free plan, production D1 backup and the pending 0007/0008 migrations before any write. After the approved deployment, smoke test the established HTTPS address from both Windows and web, public read-only access and authorized roles before calling 2.1.0 active.
4. Obtain separate approval to redistribute the verified unsigned installer. Keep public links pointing to the previously approved releases until their replacements are verified.

## Windows distribution

The x64 MSI design uses WiX 5.0.2 and Windows Installer's standard maintenance and feature interfaces. Installation targets `C:\Program Files\RENTinMOTION` with administrator approval. The Start shortcuts are **RENTinMOTION** for Connected Workspace and **RENTinMOTION - Local Workspace** for the local ledger. Windows Installer registers the application in Installed Apps, manages repair and versioned updates, rejects older MSI versions, and removes its registered programs and shortcuts during uninstall. [Setup and maintenance](WINDOWS.md)

The installer has no custom action that moves, creates or removes user profiles. Each Local Workspace continues to use its existing per-user SQLite data, settings and media locations under Qt's application-data directory. The application handles older ledger schemas through the existing backup-first migration and workspace lock. Users who previously installed the 2.0.4 per-user package can keep or separately remove that program copy. Close one version before opening the same Local Workspace profile in the other.

WiX 5.0.2 and its UI extension introduce no additional project cost under the [versioned Microsoft Reciprocal License](../../tools/connected-windows/WIX-5.0.2-LICENSE.txt). The MSI retains the original runtime notices and points to the matching Qt and MinGW source published with 2.0.4. The MSI and application are unsigned. [2.0.4 runtime distribution and corresponding source](WINDOWS_DISTRIBUTION_NOTICES.md)

## Product presentation

Connected Workspace uses the existing shared service and role checks. Local Workspace is selected explicitly and saves changes to its own ledger. Both present fleet, rental and reporting workflows. Public web access remains read-only with fictional records. Illustrative photography is disclosed in vehicle information and credits.

## Initial candidate verification

The installer was built from application commit `fbf1238feb2f90d64b22a10dd016853231241dce` using Qt 6.10.2, MinGW 13.1 and WiX 5.0.2 on Windows 11 Pro x64 (build 26300). It is retained in the development workspace as `build/commercial-2.1.0-two-workspaces/RENTinMOTION-2.1.0-Windows-x64.msi`.

| Artifact | SHA-256 |
| --- | --- |
| Windows MSI | `cc030764e227d56793b2e76c55c5c53c3b716ca93daf3953b35de0c0b0318849` |
| Packaged Windows executable | `ad35a79d7372067ba8a370e00599ad56ddda703c2ae6dd1bbd89244ec8e3b32d` |
| Pinned 2.0.4 runtime input ZIP | `63525289af3138db9c86939759899909b807682a0e8a5c6d88b3fe78e3245bf3` |

Windows Installer's administrative extraction produced an executable with the same SHA-256 as the compiled application. Authenticode reported `NotSigned` for both binaries. The compiled MSI contains the welcome, licence, feature selection and maintenance dialogs, both branding images, and the two planned workspaces. The interactive wizard opened during development, but desktop automation blocked inspection of its screens. Graphical walkthrough remains a visual review item.

The elevated [Windows lifecycle test](../../tools/connected-windows/Test-RENTinMOTION-Msi.ps1) passed clean installation, Installed Apps registration, both shortcut configurations, repair of a removed file, uninstallation, upgrade from a 2.0.99 MSI fixture, downgrade rejection and final cleanup. The upgrade installed exactly the two intended Start shortcuts, carried the desktop shortcut choice forward and left the existing Local Workspace SQLite profile byte-for-byte intact. The 2.0.99 artifact is an internal MSI fixture for upgrade sequencing. The original 2.0.4 per-user installer remains covered by its [release evidence](WINDOWS_RELEASE_2_0_4.md).

The final executable opened Local Workspace directly when launched with no arguments. The accessibility tree showed the Fleet overview, Local Workspace and the fictional-record disclosure. The normal launch and close left the existing database unchanged.

Native verification covered all 153 registered checks in groups. The 18 targeted tests passed, including SQLite restart and migration, fleet and overview rendering, fixture isolation and booking cancellation. The Windows Widgets lifecycle passed at the machine's normal scale. The 125% and 150% geometry tests passed with Windows platform scaling suppressed for those processes so their explicit Qt factors were applied once. In the 132-check remainder, 130 passed on the first run. The compact archived-rental test passed on a separate Windows run. The keyboard-resize test passed with Qt's offscreen platform, while the Windows windowed run could report the closed Inspector outside the viewport. The preceding candidate reproduced that Windows result. The local logs are `build/commercial-two-workspace-*.log`.

The extracted executable passed the native Local Workspace analytics and scoped rental drill-down check with fictional fixtures. The Connected Workspace passed `web/scripts/test-native-connected.mjs`, including a browser reservation, native check-out and return, and a native rate change visible through the shared API. Local visual evidence is retained in `build/commercial-msi-verification` and is reproducible from the [Windows test commands](WINDOWS.md#build-and-verify).

| Locally retained rendered capture | SHA-256 |
| --- | --- |
| `workspace-review-overview.png` | `fef19675870b6de209f53e62e04d8e2dc8d6a8d0d3e2cab5cfba277ebfd422b3` |
| `workspace-review-analytics.png` | `647e1b7d38915ac18e85761e7affb02eaadb0911495edc100ed86014cf73c668` |
| `workspace-connected.png` | `b2c0d223f301a154b24bb40a04f6152fd4567476347cda6fe485f2e78769f35b` |

`npm run typecheck` and `npm test` passed, with all 11 web checks green. Browser review on the local Worker verified that customer and rental desk sign-in expose read-only access and that the vehicle image disclosure appears in the site footer.

## Product language checkpoint

The follow-up reviewed user-visible metadata, sign-in, customer quotes and bookings, the rental desk, Windows workspaces, reservation labels, action messages and setup text. Public sign-in explains read-only access and that records are for illustration. Product documentation links to the release archive for earlier screenshots and videos. The design system now requires a copy review alongside visual acceptance.

That local package is `build/commercial-2.1.0-product-language/RENTinMOTION-2.1.0-Windows-x64.msi`. Application source is `8bc0006a269b6562f9644dd8ac5a3d017079fd63`. The MSI SHA-256 is `6ad24fb104043d64c7fc10a91354e34d16ba73d359174cc31a53cf56ae7f20c4`. Windows Installer extraction produced an executable matching the compiled SHA-256 `74bb44faad38f79b51820e47e7b0c05cb16e84aebafacd5a439946b4fe2e1c24`. The MSI is unsigned. The revised setup terms were verified in its compiled licence dialog.

The 16 targeted Windows tests passed. The packaged executable opened Local Workspace, its rental and reservation forms, and Connected Workspace sign-in. The reservation form displayed `Customer 01`. The Local Workspace database was unchanged after review. The packaged Connected Workspace passed the shared booking, analytics drill-down and rate-update test against disposable D1. A local browser run checked customer sign-in, catalogue, quote form and bookings, plus staff sign-in, overview, analytics, bookings and fleet. Web type checking and all 11 tests passed. The revised HTML description was verified in the web build.

## Approval

Review the 2.1.0 candidate before approving source promotion and deployment. Public Windows redistribution requires its separate owner approval, including the matching source and verified checksum.
