# RENTinMOTION 2.1.0 | Owner acceptance

Final installer creation, publication, deployment and promotion are on hold until the owner completes this review and explicitly approves the product. Earlier release evidence remains available in the [2.1.0 candidate record](COMMERCIAL_RELEASE_2_1.md). This review uses the working application and a loopback service with authenticated, writable accounts. Existing public releases are outside this review.

Run the [automated acceptance suite](AUTOMATED_ACCEPTANCE.md) for routine verification of the candidate. Its coverage matrix identifies which checklist items have automated evidence and which still need targeted verification or owner judgment. Keep previous manual evidence and final approval separate from test-run results.

## Open and sign in

Use the email and password you configured to sign in to the web rental desk or Windows Connected. If an account still needs a password, issue a private setup link in **Accounts**. The account holder chooses their password in the browser. Change your display name, email or password under **My account** → **Account settings**. Only accounts awaiting migration need **Use existing access key**. [Password pilot and limitations](ACCOUNT_MANAGEMENT.md#password-pilot-for-owner-review)

| Experience | Entry point | Sign-in |
| --- | --- | --- |
| Customer portal | [Local customer portal](http://127.0.0.1:8788/#access) | Use an enrolled customer email and password. |
| Web rental desk | [Local rental desk](http://127.0.0.1:8788/desk) | Use an enrolled administrator or rental agent email and password. |
| Windows Connected Workspace | Open the **Connected Workspace** review shortcut | Use the same staff email and password. Its service address is preconfigured as `http://127.0.0.1:8788`. |
| Windows Local Workspace | Open the **Local Workspace** review shortcut | The Windows user opens its separate review ledger directly. |

| Account | Role | Local email |
| --- | --- | --- |
| Initial administrator | Administrator | `admin@rentinmotion.invalid` until changed in **My account** |
| Sipho Naidoo | Rental agent | `agent@rentinmotion.invalid` |
| Ari Mokoena | Customer | `ari@rentinmotion.invalid` |
| Leo Maseko | Customer | `leo@rentinmotion.invalid` |

Use **Accounts** to manage people and sessions and to issue password setup or reset links. Links expire after 30 minutes and work once. **Explore customer account** and **Explore rental desk** open the public read-only experiences. Browser tabs in the same profile and origin share one session. Use a private browser window or another browser for a second web role. Windows Connected has its own independent session. [Account management and initial setup](ACCOUNT_MANAGEMENT.md)

The Windows review shortcuts are in `build/owner-acceptance`. After a reboot, open **Start local service**, then reopen the review shortcuts or local URLs. Existing review accounts and data are reused. The service runs on this PC while its process is open. The desktop uses the Qt runtime in the review directory.

## Capabilities and role boundaries

| Capability | Customer web | Rental agent web and Windows Connected | Administrator web and Windows Connected | Windows Local Workspace |
| --- | --- | --- | --- | --- |
| Browse and compare | Public fleet, vehicle type and search, sort by name or rate, date-based ZAR quote | Fleet register, search, type and availability filters, vehicle details | Same as rental agent, plus reporting drill-through | Gallery and Table, vehicle search/sort/status, inspector, model photos and source information |
| Reserve | Authenticated customer books an available vehicle after reviewing a quote and sees their own records | View/filter/sort/paginate all connected bookings, select and inspect a booking | Same as rental agent | Create scheduled reservations against supplied customer profiles, review quotes, convert on pickup day after inspection |
| Cancel, check out and return | Cancel own reserved booking through pickup day. No staff actions. | Cancel eligible reservations, record check-out in the pickup window and record returns | Same as rental agent | Cancel a reservation, book immediately or convert a reservation, record vehicle condition, extend eligible rentals, return and archive. |
| Manage fleet | View listed vehicles and current rates | View fleet and current availability | Change listing and daily rate. Active and outstanding reservations can prevent delisting. | Add/edit vehicles, choose or restore photos, set dated maintenance, complete maintenance, retire vehicles. Removal is constrained by history and usage. |
| Analyse | Own history | Operational register and filters | Overview, 7/30/90-day reports, booked and returned contract value, occupancy-based utilisation, booking trends, availability, vehicle ranking and operational queues with drill-down | Overview and local reporting, contract totals, starts, local vehicle ranking, due/overdue queues, period drill-down to rentals, filtered CSV export |
| Account and workspace settings | Password sign-in, display name, email and password changes, manage own sessions | Same account settings with separate browser and Windows sessions | Same as rental agent, plus user creation, role assignment, activation, password resets and session management | Report and Fleet preferences, SQLite data and photos in the separate review profile, backup and restore-candidate verification |

Customers cannot list another customer's records or use staff pages. Rental agents cannot change rates/listings or open administrator reporting. Initial and refresher web views enforce the roles assigned by the service. Connected bearer sessions live in memory. Local Workspace relies on the Windows user and local profile, with no application accounts or shared staff roles. The Local Workspace does not accept personal contact information in its rental form. Customer profiles are fixed names for the review. Its archived contracts are retained. Permanent archived deletion belongs to the separate historical diagnostics path, outside normal acceptance.

## South African rental records

The local review is framed as a Johannesburg operation serving pickups in Rosebank and at O.R. Tambo. Branch names and masked Gauteng plates here help anchor the acceptance scenarios. The current data model has no branch, pickup location or registration field. Vehicle IDs identify the same vehicles throughout the workflows. Adding branch or registration management is a separate product decision.

| Fleet unit | Configuration represented | Current connected daily rate | Review location | Masked registration example |
| --- | --- | ---: | --- | --- |
| C002 Ford Ranger | Double Cab, 4 doors | R 700 | O.R. Tambo | JL 42 •• GP |
| C004 Suzuki Swift | 1.2 hatchback, 5 doors | R 350 | Rosebank | KR 86 •• GP |
| C005 Kia Picanto | City hatchback, 5 doors | R 310 | Rosebank | LH 32 •• GP |
| C008 Toyota Corolla Cross | Compact SUV, 5 doors | R 650 | O.R. Tambo | LZ 24 •• GP |
| M001 Honda CB500F | 471 cc motorcycle | R 280 | Rosebank | JK 57 •• GP |
| M002 Yamaha MT-07 | 689 cc motorcycle | R 300 | Rosebank | KP 71 •• GP |

The rates are illustrative ZAR values. The plates show a format and intentionally omit identifying characters. Vehicle photos indicate models. [Ford Ranger](https://www.ford.co.za/vehicle/ranger/specs/) · [Suzuki Swift](https://www.suzukiauto.co.za/specs/swift) · [Kia Picanto](https://www.kiamotors.co.za/models/kia-picanto/) · [Toyota Corolla Cross specifications](https://media.cdntoyota.co.za/toyotacms/attachments/cle6tays400zi0pqlifwad22u-corolla-cross-spec-sheet-2023.pdf) · [Honda CB500F](https://hondanews.eu/gb/en/motorcycles/media/pressreleases/343630/22ym-honda-cb500f) · [Yamaha MT-07](https://yamaha.co.za/product/2025-mt-07/) · [Gauteng registration series](https://www.sanews.gov.za/node/7314)

The isolated connected register seeds 31 Johannesburg booking references, `R-JHB-2401` through `R-JHB-2431`, across two customer accounts and six fleet units. It includes variable rates, 2–7 day terms, early and late returns, cancellations, active and overdue contracts, and scheduled pickups. `2426` is overdue, `2427` is due today, `2428` is eligible for today's handover, `2429` and `2430` are upcoming, and `2431` is a past pickup. References in that sentence use the `R-JHB-` prefix. Local Workspace opens all 131 catalogue units with normalized body configurations and an independent 27-contract history. `R424` is overdue, `R425` is due today, and `R426` remains on rent. New Local Workspace reservations are created through the application during review. Seed dates are relative to the first launch and remain fixed afterwards, so some date-sensitive checks should use a fresh reservation for today's date on later review days.

Customer and employee names are invented. The review contains no actual personal contact details or identifiable plates. Initial history is written only to the dedicated review stores. The normal Local Workspace profile, previous local D1 state and hosted data are outside those stores. Relaunching retains changes made in review.

## Readiness evidence

The running service passed sign-in for all four local accounts. An administrator saw 90-day analytics, the overdue return and today's eligible pickup. The agent could access the booking register, and the service refused administrator reporting for that role. The two customer histories were disjoint, and customer sessions were refused access to the staff register. Both database files passed SQLite integrity and foreign-key checks. Local Workspace held 131 vehicles and 27 contracts, of which 3 were active, 18 returned and 6 archived. The connected review register held 33 bookings, including the 31 Johannesburg scenarios. The audit checked vehicle and contract identity, representative vehicle configurations, chronology, handover timestamps, rates and terms. Four native E2 checks, web type checking and all 11 web tests passed.

The Connected Workspace review shortcut launches `build/owner-acceptance/app/RENTinMOTION-2.1.0-AccountManagement.exe` with SHA-256 `2e7fbd67713933394c0ab6058480f25eb894eba7acd90f94ce4fe08a8293c764`. The Local Workspace review shortcut continues to launch `build/owner-acceptance/app/RENTinMOTION-2.1.0-Signature.exe` with SHA-256 `3911fd61d6ea121c497abe2a8b75d8cf5c28b6b32f7ebfad2ca4ab56a0294439`. Each shortcut uses its existing owner review store. Earlier candidate executables remain in the review runtime.

The connected sign-in review removed the version banner, the extra rental desk heading and the local storage reminder. **Sign-in options** now groups the existing access-key and service-address controls. The default password view was reviewed in maximised and compact Windows layouts, and the expanded controls were reviewed in the compact layout. `web/scripts/test-native-connected.mjs` passed with Windows, Qt 6.10.2 and disposable D1. Logs are in `build/owner-acceptance/sign-in-review`.

The business intelligence review passed web type checking and all 12 tests, a local production Worker dry run, the Windows connected smoke with a vehicle-scoped duration drill-down, the independent Local Workspace smoke and eight focused native CTest regressions. An authenticated browser walkthrough checked the operations queue, prior-period comparisons, the Suzuki Swift filter and the contract-length drill-down to its matching booking. The owner Local Workspace opened its existing ledger and displayed the 30-day comparison. Standard, maximised and compact Windows captures and logs are under `build/owner-acceptance/analytics-review`.

The dashboard communication review checked navigation groups, queue timing and prior values in the authenticated local rental desk. Windows 11 with Qt 6.10.2 passed `web/scripts/test-native-connected.mjs`, `--offline-parity-smoke` and six focused CTest regressions, including keyboard and live resizing with the Windows platform plugin. The connected smoke also checked arrow-key focus across the operations and account groups. Web type checking and all 12 integration tests passed. Windows renders and logs are under `build/owner-acceptance/visual-communication-review`. Visual acceptance remains pending.

The Royal Graphite signature review checked loaded artwork, heading geometry and the current South African time in the authenticated Rental Desk. Chrome rendered both local portals in wide and 390 px layouts. Windows Qt 6.10.2 rendering and workflow evidence is in `build/owner-acceptance/signature-review`. The native coverage includes the signed-in clock and artwork bounds, a stale clock recovering on the next tick, standard, maximised and compact captures, and six shell and overview regressions. Web type checking, the production asset build and 12 local integration tests passed.

The account panel review checked equal-width actions at desktop and 390 px, initials and role display, opening account settings and personal sessions, and the staff-only Rental Desk shortcut. A separate read-only customer session showed only sign-out in the panel and returned to sign-in afterwards. Web type checking and 12 integration tests passed. The Windows Connected smoke checked the personal session route, display-name editing, password enrolment and sign-out from the panel. Four native shell regressions passed. Windows renders and logs are under `build/owner-acceptance/account-panel-review`.

The password feedback review verified the three meter states in the local browser and Windows Connected. All 12 web tests passed, including the 9- and 10-character boundary and recovery rejection of a common password. Windows enrolled a 10-character password through the settings panel and used it in both clients with an isolated review account. Native capture and log evidence is under `build/owner-acceptance/password-meter-review`.

All 12 web tests passed for the account register changes. The tests verified administrator name edits, deletion of a disposable account with an active session, invalidation of its outstanding reset link, and protection for the current administrator and rental records. Chrome confirmed the **Full name** edit, the delete confirmation and its cancel action on the local review screen. The Windows Connected smoke saved the name and confirmed deletion of a separate account in disposable D1. Logs and captures are under `build/owner-acceptance/account-crud-review`.

The visual pass checked uniform catalogue cards, aligned register columns, right-aligned monetary values and the placement of photo disclosures. Both web portals were checked at 1440 × 900, 1920 × 1050 and 390 × 844. On Windows with Qt 6.10.2, Local Workspace was checked at 1280 × 820 and 1024 × 700, and Connected Workspace at 1280 × 840 and 650 × 720. Windows maximised to 1366 × 697 during the final captures. Compact web tables scroll horizontally within their panels. Compact Windows Connected registers stack their details below the list, with scrollable content in both panels. Captures and Windows smoke logs are in the local directory `build/owner-acceptance/visual-review-final`. The connected regression used an isolated database to verify analytics, booking drill-down, check-out, return, rate editing and role access. Final installer creation and publication are paused pending owner acceptance.

Verification passed with `npm run typecheck`, `npm test` (11 tests) and `npm run build` in `web`, the Windows `--offline-parity-smoke` and `web/scripts/test-native-connected.mjs` runs, and 10 CTest checks for the Windows catalogue, photo details, overview and Recent Contracts.

For the account-management revision, local migration 0007 preserved the seven account rows, their existing credentials, 52 bookings and six vehicles. SQLite integrity and foreign-key checks passed. All four existing writable review sign-ins and sign-outs passed on port 8788 afterwards. `npm run typecheck` and `npm test` (12 tests) passed. The native integration check exercised the Accounts screen, current Windows session, key issuance and agent session view using an isolated database. The Accounts captures and migration evidence are in `build/owner-acceptance/account-review`. The authenticated web interface remains on the owner manual checklist. [Implementation and feasibility](ACCOUNT_MANAGEMENT.md)

## Manual checklist

Record each result as **Pass**, **Issue** or **Deferred**. Include the experience, role, contract or vehicle ID, expected and observed result. Keep credentials and private links out of screenshots and feedback.

### Authentication and owner control

1. If your administrator account is awaiting setup, open its private link in a browser and choose a password of at least 10 characters. Sign in to the local rental desk with your administrator email and password.
2. Go to **My account** → **Account settings**, enter your preferred email and the current password, and leave the two new-password fields blank to keep the password you just set. Select **Save sign-in details**. Your existing sessions end. Use your new email and password from then on.

Use a separate review account to test recovery and deactivation. Keep your administrator session for managing that account.

Local display-name verification passed with `npm run typecheck`, `npm test` (12 tests), `web/scripts/test-native-connected.mjs` on Windows with Qt 6.10.2, and `--offline-parity-smoke`. The native check saved a name in the Windows Profile, retained the session and verified the name at web sign-in. Standard, maximised and compact Windows Profile captures are in `build/owner-acceptance/profile-review` and use an isolated review account. The updated Windows Connected review window was launched for owner verification.

| Check | Steps and expected result |
| --- | --- |
| Password sign-in | Sign in to both the local rental desk and Windows Connected with your updated details. Check **Show** and **Hide** on either client. |
| Change your display name | In Windows Connected or the web rental desk, open **My account** → **Account settings**, edit **Display name** under **Profile**, and select **Save display name**. Confirm the sidebar and avatar update and you stay signed in. Refresh the web portal or reopen **My account** in Windows to confirm the same name appears. |
| Account creation and roles | In **Accounts**, select **New account** and create a rental agent. Copy the setup link, open it in a separate browser session, and choose that account's password. Sign in as the agent and confirm the rental desk is available and **Accounts** is absent. Assign the Customer role and sign back in at the customer portal. Confirm staff features are restricted. |
| Edit or delete a managed account | Select a separate review account in **Accounts**, edit **Full name**, and select **Save account**. Verify the updated name in the register. Open **Delete account** on a disposable account without rentals, cancel once and confirm the account stays listed. Confirm deletion when ready and check that the account disappears. Verify that the signed-in administrator and accounts with rental history are protected. |
| Change your password | In one client, open **My account** → **Account settings**, enter the current and new passwords, and save. Refresh the other client and confirm it requires sign-in. Verify both clients accept the new password and reject the old one. |
| Reset a user's password | In **Accounts**, select the review account and choose **Reset password**. Redeem the link in a separate browser session. Confirm the previous password, existing sessions and reuse of the link are refused. |
| Deactivate and reactivate | Set the review account to inactive and save. Check that its session ends on the next protected request and sign-in is refused. Set it active, save and confirm its current password works again. |
| Revoke one session | Sign in as the administrator on web and Windows. In the web rental desk, open **Accounts**, select your account, and choose **End session** beside the Windows session. In Windows choose **Refresh**. Confirm Windows returns to sign-in and the web session stays active. |

- [ ] Compare the signed-in customer portal with **My account** in the web and Windows Rental Desk. Verify the initials, assigned role, and ordered and aligned actions, including **Sign out** last. Open **Manage sessions** and check that the list shows your sessions. Confirm that **Open rental desk** appears in the customer account panel for staff and is absent for a customer.

For a forgotten password, another administrator issues a private reset link. If every administrator loses access, a trusted operator is still required. The pilot uses administrator-assisted recovery and has no automatic email delivery.

- [ ] Compare standard, maximised and compact layouts. Check card geometry and daily-rate placement, Recent Contracts reference, vehicle, status and value columns, and access to controls inside scrollable registers and details panels. Confirm model photo information is available in vehicle details or catalogue information.

### Customer web

- [ ] Browse the catalogue without signing in. Search a make/model, switch car/motorcycle filters, change sorting and select a vehicle to quote. Check photos and date inputs at desktop and narrow widths.
- [ ] Quote a 1–3 day period in ZAR. Try a past pickup, return on pickup, an unavailable date and overlapping dates. Verify the rate and total and check that changing quote inputs requires a fresh quote.
- [ ] Sign in as Ari. Confirm a free reservation and record its booking ID. Open My bookings and inspect dates, status and rate. Refresh and confirm it persists.
- [ ] Sign in as Leo in a separate session. Verify Ari's reservation is absent. Switch back and cancel Ari's eligible reservation. Check retained cancellation history and that availability returns.
- [ ] Compare the read-only entry with signed-in access. Confirm the read-only account has no reserve or cancel controls. Verify sign-out and the role-appropriate landing links.

### Rental desk on web and Windows Connected

- [ ] Open **Overview**. Check active rentals, overdue returns, missed pickups and the next seven days of pickups. Open a specific record from the queue. Select an availability category and confirm the Fleet register opens with the matching status.
- [ ] Open **Analytics**. Switch between 7, 30 and 90 days and compare the selected dates with the preceding equal-length period. Select a vehicle and verify the KPIs, chart intervals, contract lengths and ranking use that scope. Select a short final interval, then open the matching booking records. Try a period or vehicle with no previous activity and check the missing comparison message.
- [ ] Compare web and Windows Connected icons and the separation between **Operations** and **Account & access**. Check that overdue and missed pickups have readable labels and timing, zero alerts are neutral, and comparable analytics cards show the prior value and direction. In Local Workspace check that the same analytical cues reflect its own ledger.
- [ ] Check the silver header signature on each workspace page and the dark sidebar signature above the clock in expanded navigation. Compare date and 24-hour SAST time across both Windows modes and the web desk. Resize or collapse the layouts and verify that titles, actions and the clock still fit. Check the customer portal header treatment at desktop and phone widths.
- [ ] Review booked contract value, vehicle-day utilisation, pickups and cancellation share. Check the comparison units, the booked value contribution by vehicle and the current availability breakdown. Follow the contract-length and idle vehicle drill-downs. Compare the same vehicle and dates in both connected clients.
- [ ] Repeat these role checks in both clients. With Sipho, sign in, search booking ID/customer/vehicle, use status and date filters, change sorting and page through results. Select a record and verify rates, dates, state and action availability. Confirm rate/listing controls and administrator analytics are unavailable.
- [ ] Check out `R-JHB-2428` on its pickup day, or create a free reservation for today. Confirm the other client sees the new active state after refresh. Return the car in the other client and confirm the first client sees the return and the vehicle becomes available.
- [ ] Cancel an eligible reservation in one desk and check the result in the other desk and the owner's customer history. Try a future check-out or action on a closed booking and check that the interface prevents it.
- [ ] Sign in as the administrator. Change the Kia Picanto daily rate and compare an existing contract rate with a new quote. Try to take it out of service while an outstanding reservation remains. After the Suzuki Swift handover and return, take it out of service, verify it disappears from the customer fleet, then restore the listing and rate.
- [ ] Check the vehicle inspector, fleet type/availability filters, sorting and vehicle-to-booking navigation. Review narrow and wide layouts, keyboard focus, loading, empty states, confirmation and failed sign-in. Sign out and back in to confirm the record changes were saved.

### Windows Local Workspace

- [ ] Review the Overview return priorities and availability. In **Analytics**, compare periods, filter a vehicle, and inspect booked and completed values, starts, scheduled duration and utilisation based on local rental dates. Drill from an interval or duration band into Rentals and clear the filter. Cancellation comparisons belong to the connected booking records.
- [ ] Browse Gallery and Table. Search, change sorting, use availability/type filters, and inspect a vehicle. Review the full photograph and source. Add a realistic car or motorcycle, attach an approved local image, replace or restore its photo, change its rate and verify the changes after reopening. Use a new unit to exercise removal or retirement, and verify history protection on a vehicle with contracts.
- [ ] Open **Customers & reservations** from Rentals. Select a named profile and a free unit. Create a future reservation, verify the total and cancel it. Create another for today and convert it with a checkout condition. Try overlapping dates, an invalid date and an ineligible conversion.
- [ ] Use **New rental** for a different available vehicle. Confirm a quote with checkout inspection, extend an eligible contract after reviewing the added charge, and record the return condition. Confirm the status, availability, inspection and retained history. Archive a returned contract and confirm it remains in History.
- [ ] In Fleet schedule maintenance for an unoccupied vehicle, check it is unavailable on the maintenance dates and complete the maintenance record. Test the preventive check against an incompatible reservation or active rental.
- [ ] Open **Reports & settings**. Filter by date, vehicle and status. Export a CSV to a new file, check its totals and columns, keep the file local, and verify saving Fleet/report preferences persists. Restart, confirm records and settings survived, and verify the connected rental desk has its own records.
- [ ] With the Local Workspace closed, run the review backup and restore-candidate shortcuts in order. Check that the backup exists, the restore candidate is separate, and the active ledger reopens with the original state. Set aside an already generated candidate if repeating this check so the existing safeguard can protect it.

### Product and access decisions

- [ ] Accept or request changes to wording, visual polish, parity, data realism and ease of completing each role's work.
- [ ] Decide whether structured branch, pickup/return location or registration data is needed. Existing configuration uses internal fleet IDs, no location fields and no registration capture.
- [ ] Decide whether to evaluate passkeys, more flexible Local Workspace customer profiles, or human-readable references for new connected bookings. Current connected booking IDs retain their full request identity and Local Workspace reports use its own sequence.
- [ ] Decide whether the approved scope needs any new payments, deposits, invoices, profit/tax reporting, sync or extra fleet management in the connected service. The current build has no payments, no synchronisation between Local and Connected, no native customer sign-in and no connected vehicle creation/deletion.
- [ ] Record explicit owner acceptance or the changes required. Give release approval separately when ready. Installer visual review and final distribution remain paused during this acceptance.
