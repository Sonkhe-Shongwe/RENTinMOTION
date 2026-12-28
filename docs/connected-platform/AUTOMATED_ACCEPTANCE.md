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
| Windows Local Workspace | Qt mouse navigation through Overview, Analytics and Fleet, rendered report drill-down, existing fleet, rental, lifecycle and SQLite regressions | Some full keyboard and mouse journeys for vehicle photos, maintenance, reservations, reports/settings and recovery still lack complete end-to-end input coverage. |
| Windows Connected Workspace | Rendered Qt overview and analytics, keyboard booking search, mouse check-out, return and rate save, invalid/valid rendered password sign-in and role checks | Some account and analytics steps call controllers or invoke QML directly. Full Windows OS accessibility automation and physical presentation review remain unverified. |
| Customer web portal | Playwright catalogue, quote, invalid dates, overlapping booking refusal, reservation, history, ownership, cancellation and read-only access. Existing Worker tests cover concurrent writes. | Wider date, vehicle range and failure-state combinations. |
| Web Rental Desk | Playwright account actions, booking search, handover, return, listing guard, relisting, rate, read-only queues, pagination, sorting and filters | Wider queue and confirmation states, plus pagination under concurrent changes. |
| Backend services and databases | Existing Worker/D1 migration, permission, contention, reporting and lifecycle tests | Hosted quotas, deployed configuration and production data are outside this run. |
| Cross-platform connectivity | Rule-driven Windows and web journey shares one ephemeral Worker. Browser reserves, Windows processes handovers, then browser verifies history, profile and rate. | Hosted connectivity, and every direction of every mutation, are unverified. |
| Authentication, account management and roles | Browser setup/reset, password minimum, incorrect password, change, revocation, activation, role reassignment and rename/deletion. Connected Qt covers incorrect and valid password submission. | Wider combinations of account and credential settings. |
| Rental lifecycle | Browser and Windows connected handovers and returns. Customer cancellation and retained history. Native controller and SQLite tests cover Local Workspace contracts. | Full Local Workspace lifecycle through rendered controls remains incomplete. |
| Analytics accuracy and consistency | Browser assertions for scoped contract value and its prior-period comparison, utilisation, scheduled pickups, cancellation share, fleet availability, empty scope and chart-to-register filters. Worker and native tests cover additional reporting and drill-downs. | Wider period, availability and chart interval boundaries. |
| Persistence, backup and recovery | Browser state across a local Worker restart and a point-in-time recovery into a separate local D1 store. Native storage tests cover SQLite backups and restore candidates. | Hosted D1, password verifier data stored in Durable Objects, and installed-app profile migration require separate evidence. |
| Visual and responsive layout | Browser geometry, loaded photography and keyboard input at 390, 1024 and 1366 px, setup dialogue bounds, Qt at supported Windows sizes | Approved pixel baselines, comprehensive clipping checks and subjective Royal Graphite acceptance are unverified. |
| Installer, update, repair and uninstall | Existing opt-in quiet MSI suite, with historical release evidence preserved | It remains skipped unless run on a clean elevated VM with the appropriate binaries. Review the interactive wizard and distribution prompts separately. |

## What the owner still reviews

1. **Compare the Windows Connected Workspace and web Rental Desk.** Open Overview, Analytics and Accounts in each. At a normal and compact size, decide whether you can spot the next action, understand the reporting comparisons, and reach the booking and account controls comfortably.
2. **Use the customer journey at phone and desktop widths.** Judge whether price, dates, availability and the next step are clear. Review the messages for unavailable dates and read-only access.
3. **Open the Windows Local Workspace.** Judge whether workspace identity, local record storage and the rental workflow are clear without help. Try keyboard-only navigation if that is part of how you work.
4. **Decide on credential recovery and approve the product.** Confirm whether administrator-assisted password recovery works for your team. Record any changes required and give explicit product acceptance when ready. The installer wizard, elevation, and Windows trust prompts are reviewed after the packaging gate opens.

The automated report separates unmet technical coverage from product judgment. Remaining native gestures and any future hosted recovery rehearsal can be automated when their fixtures and environment are available.

## Initial verification

The local run of `npm --prefix web run acceptance` on Windows 11 with Node 24, Qt 6.10.2 and installed Chrome passed all 153 configured CTests, 12 Worker/design tests, five Playwright journeys, and the standalone Local Workspace render check. The Windows and web journey reserved through the customer UI, drove the Qt check-out and return controls, and verified the committed return, rate and administrator display name in the browser. The MSI stage was skipped. The local report is in `build/acceptance/run-swMm1u/`. This working-tree run was based on `5eb73ab` and awarded zero acceptance points.

The web-only CI rehearsal passed locally and generated a credential-redacted summary. The GitHub workflows themselves still require an actual CI run. Packaging, deployment and publication remain paused.

## Follow-up verification

The working-tree run based on `2bfbd6c` passed 153 configured CTests, 12 Worker/design tests, seven Playwright journeys and the Windows Local Workspace render check. The expanded tests verified browser validation and read-only controls, Rental Desk queues and chart drill-down, Connected Workspace password and rate controls, and recovery of a reservation from a separate local D1 snapshot. The original test store retained its later cancellation. The HTML and JSON reports are in `build/acceptance-followup/run-HhfNmB/`. The MSI stage was skipped. No additional acceptance points were awarded.
