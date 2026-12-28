# RENTinMOTION automated acceptance

Use this suite for repeatable regression testing of the 2.1 candidate. The [owner review](OWNER_ACCEPTANCE.md) remains the record of previous manual evidence and the source for product judgment. An automated pass verifies the listed checks. Release approval is separate.

## Run the suite

From the repository root, with the existing `web` dependencies installed, run:

```powershell
npm --prefix web run acceptance
```

Node 24 is required. The runner reuses installed Chrome on Windows and the configured `build/connected-win` Qt/CMake build when available. Set `RIM_BROWSER_CHANNEL` to select another Playwright-supported installed channel, or install Chromium with `npx playwright install chromium` from `web`. A different configured Qt build for the same checkout can be supplied with `--native-build <directory>`. The connected CI job runs `--web-only`. The existing native CI job retains the CTest inventory and uses its Windows executable for the targeted browser-to-Windows journey.

Local CTest uses the configured build's test inventory. The existing LDW build has 153 tests and leaves the two optional Inter font trial cases disabled. Native CI enables the font trial in its full inventory.

Reports live in `build/acceptance/run-*/`. Open `index.html` for the consolidated results or read `report.json` for automation. A nonzero exit means a failure or interruption. Check skipped and unverified rows before using a completed run as evidence. Playwright also emits native JSON, screenshots and failure traces. CTest emits JUnit and a command log. Keep detailed browser artifacts local because they can show generated setup links, ephemeral passwords and fixture records. CI publishes only redacted summaries with short retention.

Each browser journey launches its own loopback Worker with a freshly migrated temporary D1 database. The run creates in-memory credentials for seeded accounts and drives account changes in temporary browser contexts. It never uses the owner-review launcher, its persistent D1 directory, the owner shortcuts, public endpoints or saved credentials. The Windows smoke uses its isolated capture/temporary workspace and the native tests' existing fixture guards. Sessions and services are scoped to the run. A normal exit or failure closes browser contexts and the temporary Worker. The runner also stops its active child tree on timeout or interruption. No build stage creates final installers, publishes releases, or deploys.

### Windows installer verification

The suite can call the existing MSI regression in an elevated, disposable Windows VM with an empty RENTinMOTION installation location. Supply previously prepared, approved test packages:

```powershell
npm --prefix web run acceptance -- --installer C:/qa/candidate.msi --upgrade-fixture C:/qa/qa-upgrade-2.0.99.msi
```

The script checks machine registration, shortcuts, repair, upgrade, downgrade rejection, uninstall and retention of an isolated profile sentinel. Native SQLite migration and recovery have their own fixture tests. An MSI run must use the current candidate and suitable upgrade fixture to establish current installer evidence. Interactive wizard presentation, Windows trust prompts and an end-to-end installed-app data migration remain separate evidence. The installer stage is skipped by default during owner review.

## Checklist coverage

| Owner checklist area | Automated evidence | Remaining coverage |
| --- | --- | --- |
| Windows Local Workspace | Qt rendered overview/analytics/navigation smoke, existing fleet, rental, lifecycle and SQLite regressions | Some full keyboard and mouse journeys for vehicle photos, maintenance, reservations, reports/settings and recovery still lack complete end-to-end input coverage. |
| Windows Connected Workspace | Rendered Qt overview, analytics, filter/drill-down, role navigation, account workflow, check-out and return | Some workflow steps call controllers directly. Full Windows OS accessibility automation and physical presentation review are still unverified. |
| Customer web portal | Playwright catalogue, quote, reservation, history, customer isolation and cancellation. Existing Worker tests cover validation and reservation contention. | Expand browser checks for availability conflicts and all unauthenticated/read-only branches. |
| Web Rental Desk | Playwright account actions, booking search, handover, return, fleet rate and analytics; Worker tests exercise role gates and drill-down scope | Further UI permutations for sorting, pagination, queues, listing guards and confirmation states. |
| Backend services and databases | Existing Worker/D1 migration, permission, contention, reporting and lifecycle tests | Hosted quotas, deployed configuration and production data are outside this run. |
| Cross-platform connectivity | Rule-driven Windows and web journey shares one ephemeral Worker. Browser reserves, Windows processes handovers, then browser verifies history, profile and rate. | Hosted connectivity, and every direction of every mutation, are unverified. |
| Authentication, account management and roles | Browser setup/reset, password change, revocation, activation, role reassignment, rename/deletion, plus native and Worker coverage | Wider browser coverage for sign-in failure, minimum-length enforcement and all combinations of account settings and roles. |
| Rental lifecycle | Browser and Windows connected handovers and returns. Customer cancellation and retained history. Native controller and SQLite tests cover Local Workspace contracts. | Full Local Workspace lifecycle through rendered controls remains incomplete. |
| Analytics accuracy and consistency | Independently expected fixture totals, scoped web booked value and existing Worker/natively rendered checks | Extend browser assertions across availability, utilisation, comparisons, chart intervals and empty scopes. |
| Persistence, backup and recovery | Browser state across a local Worker restart, native storage tests and SQLite backups/restore candidates | Hosted D1 recovery and installed-app profile migration still need evidence. |
| Visual and responsive layout | Browser geometry, loaded photography and keyboard input at 390, 1024 and 1366 px, setup dialogue bounds, Qt at supported Windows sizes | Approved pixel baselines, comprehensive clipping checks and subjective Royal Graphite acceptance are unverified. |
| Installer, update, repair and uninstall | Existing opt-in quiet MSI suite, with historical release evidence preserved | It remains skipped unless run on a clean elevated VM with the appropriate binaries. Review the interactive wizard and distribution prompts separately. |

Use the run report when deciding which automated checks need attention. Owner review can focus on visual quality, usability and accessibility judgment, product scope decisions and release approval. Any unverified behavior still requires additional tests or targeted manual verification before claiming coverage.

## Initial verification

The local run of `npm --prefix web run acceptance` on Windows 11 with Node 24, Qt 6.10.2 and installed Chrome passed all 153 configured CTests, 12 Worker/design tests, five Playwright journeys, and the standalone Local Workspace render check. The Windows and web journey reserved through the customer UI, drove the Qt check-out and return controls, and verified the committed return, rate and administrator display name in the browser. The MSI stage was skipped. The local report is in `build/acceptance/run-swMm1u/`. This working-tree run was based on `5eb73ab` and awarded zero acceptance points.

The web-only CI rehearsal passed locally and generated a credential-redacted summary. The GitHub workflows themselves still require an actual CI run. Packaging, deployment and publication remain paused.
