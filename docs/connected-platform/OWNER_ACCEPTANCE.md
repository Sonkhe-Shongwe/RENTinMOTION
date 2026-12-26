# RENTinMOTION 2.1.0 | Owner acceptance

Final installer creation, publication, deployment and promotion are on hold until the owner completes this review and explicitly approves the product. Earlier release evidence remains available in the [2.1.0 candidate record](COMMERCIAL_RELEASE_2_1.md). This review uses the working application and a loopback service with authenticated, writable accounts. Existing public releases are outside this review.

## Open and sign in

The local password pilot is available for manual review. Use the privately issued one-time setup link to choose your initial password, then sign in with the same email and password in the web rental desk or Windows Connected. Change the email or password at any time under **My account**. Only accounts that have yet to enroll use **Use existing access key**. [Password pilot and limitations](ACCOUNT_MANAGEMENT.md#password-pilot-for-owner-review)

| Experience | Entry point | Sign-in |
| --- | --- | --- |
| Customer portal | [Local customer portal](http://127.0.0.1:8788/) | Select **Sign in**. Use Ari or Leo's email and access key. |
| Web rental desk | [Local rental desk](http://127.0.0.1:8788/desk) | Use Nomsa or Sipho's email and access key. |
| Windows Connected Workspace | Open the **Connected Workspace** review shortcut | Service address `http://127.0.0.1:8788`. Use Nomsa or Sipho's email and access key. |
| Windows Local Workspace | Open the **Local Workspace** review shortcut | The Windows user opens its separate review ledger directly. |

| Account | Role | Local email |
| --- | --- | --- |
| Nomsa Jacobs | Administrator | `admin@rentinmotion.invalid` |
| Sipho Naidoo | Rental agent | `agent@rentinmotion.invalid` |
| Ari Mokoena | Customer | `ari@rentinmotion.invalid` |
| Leo Maseko | Customer | `leo@rentinmotion.invalid` |

Use your saved access key with the local service address above. Existing keys from the initial local setup remain valid until reset. An administrator issues new keys, manages accounts and reviews sessions from **Accounts**. Copy a newly issued key into your password manager while it is shown. **Explore customer account** and **Explore rental desk** open the public read-only experiences. Browser tabs in the same profile and origin share one session. Sign out when changing role or use separate browser profiles. Windows Connected has its own sign-in and session. [Account management and initial setup](ACCOUNT_MANAGEMENT.md)

The Windows review shortcuts are in `build/owner-acceptance`. After a reboot, open **Start local service**, then reopen the review shortcuts or local URLs. Existing review accounts and data are reused. The service runs on this PC while its process is open. The desktop uses the Qt runtime in the review directory.

## Capabilities and role boundaries

| Capability | Customer web | Rental agent web and Windows Connected | Administrator web and Windows Connected | Windows Local Workspace |
| --- | --- | --- | --- | --- |
| Browse and compare | Public fleet, vehicle type and search, sort by name or rate, date-based ZAR quote | Fleet register, search, type and availability filters, vehicle details | Same as rental agent, plus reporting drill-through | Gallery and Table, vehicle search/sort/status, inspector, model photos and source information |
| Reserve | Authenticated customer books an available vehicle after reviewing a quote and sees their own records | View/filter/sort/paginate all connected bookings, select and inspect a booking | Same as rental agent | Create scheduled reservations against supplied customer profiles, review quotes, convert on pickup day after inspection |
| Cancel, check out and return | Cancel own reserved booking through pickup day. No staff actions. | Cancel eligible reservations, record check-out in the pickup window and record returns | Same as rental agent | Cancel a reservation, book immediately or convert a reservation, record vehicle condition, extend eligible rentals, return and archive. |
| Manage fleet | View listed vehicles and current rates | View fleet and current availability | Change listing and daily rate. Active and outstanding reservations can prevent delisting. | Add/edit vehicles, choose or restore photos, set dated maintenance, complete maintenance, retire vehicles. Removal is constrained by history and usage. |
| Analyse | Own history | Operational register and filters | Overview, 7/30/90-day reports, booked and returned contract value, occupancy-based utilisation, booking trends, availability, vehicle ranking and operational queues with drill-down | Overview and local reporting, contract totals, starts, local vehicle ranking, due/overdue queues, period drill-down to rentals, filtered CSV export |
| Maintain record settings | Browser session expires and can be revoked through sign-out | Staff access key and server role, separate browser and Windows sessions | Same as rental agent | Report and Fleet preferences, SQLite data and photos in the separate review profile, backup and restore-candidate verification |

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

The review shortcuts launch `build/owner-acceptance/app/RENTinMOTION-Passwords.exe` with SHA-256 `3eae2b8ffa831f2a1b69eee9a725ffe40209b325f0cd63571d5e6946f1147dcc`. They continue to use the existing owner review stores. Earlier review executables remain in the runtime. The account management build was `RENTinMOTION-Accounts.exe` with SHA-256 `d0122a027bb2ca2794dbef2b17d708f7694b09d1d7de6636eea098c710e37f57`. The visual and first readiness build hashes are recorded at checkpoint `41ad8f4`.

The visual pass checked uniform catalogue cards, aligned register columns, right-aligned monetary values and the placement of photo disclosures. Both web portals were checked at 1440 × 900, 1920 × 1050 and 390 × 844. On Windows with Qt 6.10.2, Local Workspace was checked at 1280 × 820 and 1024 × 700, and Connected Workspace at 1280 × 840 and 650 × 720. Windows maximised to 1366 × 697 during the final captures. Compact web tables scroll horizontally within their panels. Compact Windows Connected registers stack their details below the list, with scrollable content in both panels. Captures and Windows smoke logs are in the local directory `build/owner-acceptance/visual-review-final`. The connected regression used an isolated database to verify analytics, booking drill-down, check-out, return, rate editing and role access. Final installer creation and publication are paused pending owner acceptance.

Verification passed with `npm run typecheck`, `npm test` (11 tests) and `npm run build` in `web`, the Windows `--offline-parity-smoke` and `web/scripts/test-native-connected.mjs` runs, and 10 CTest checks for the Windows catalogue, photo details, overview and Recent Contracts.

For the account-management revision, local migration 0007 preserved the seven account rows, their existing credentials, 52 bookings and six vehicles. SQLite integrity and foreign-key checks passed. All four existing writable review sign-ins and sign-outs passed on port 8788 afterwards. `npm run typecheck` and `npm test` (12 tests) passed. The native integration check exercised the Accounts screen, current Windows session, key issuance and agent session view using an isolated database. The Accounts captures and migration evidence are in `build/owner-acceptance/account-review`. The authenticated web interface remains on the owner manual checklist. [Implementation and feasibility](ACCOUNT_MANAGEMENT.md)

## Manual checklist

Record each result as **Pass**, **Issue** or **Deferred**. Include the experience, role, contract or vehicle ID, expected and observed result. Keep access keys out of screenshots and feedback.

- [ ] Compare standard, maximised and compact layouts. Check card geometry and daily-rate placement, Recent Contracts reference, vehicle, status and value columns, and access to controls inside scrollable registers and details panels. Confirm model photo information is available in vehicle details or catalogue information.

### Customer web

- [ ] Browse the catalogue without signing in. Search a make/model, switch car/motorcycle filters, change sorting and select a vehicle to quote. Check photos and date inputs at desktop and narrow widths.
- [ ] Quote a 1–3 day period in ZAR. Try a past pickup, return on pickup, an unavailable date and overlapping dates. Verify the rate and total and check that changing quote inputs requires a fresh quote.
- [ ] Sign in as Ari. Confirm a free reservation and record its booking ID. Open My bookings and inspect dates, status and rate. Refresh and confirm it persists.
- [ ] Sign in as Leo in a separate session. Verify Ari's reservation is absent. Switch back and cancel Ari's eligible reservation. Check retained cancellation history and that availability returns.
- [ ] Compare the read-only entry with signed-in access. Confirm the read-only account has no reserve or cancel controls. Verify sign-out and the role-appropriate landing links.

### Rental desk on web and Windows Connected

- [ ] Repeat these role checks in both clients. With Sipho, sign in, search booking ID/customer/vehicle, use status and date filters, change sorting and page through results. Select a record and verify rates, dates, state and action availability. Confirm rate/listing controls and administrator analytics are unavailable.
- [ ] Check out `R-JHB-2428` on its pickup day, or create a free reservation for today. Confirm the other client sees the new active state after refresh. Return the car in the other client and confirm the first client sees the return and the vehicle becomes available.
- [ ] Cancel an eligible reservation in one desk and check the result in the other desk and the owner's customer history. Try a future check-out or action on a closed booking and check that the interface prevents it.
- [ ] Sign in as Nomsa. Change the Kia Picanto daily rate and compare an existing contract rate with a new quote. Try to take it out of service while an outstanding reservation remains. After the Suzuki Swift handover and return, take it out of service, verify it disappears from the customer fleet, then restore the listing and rate.
- [ ] Open Overview and Analytics. Compare 7/30/90 days, trend measures, booked and returned contract values, utilisation, ranking, availability, overdue returns, upcoming and missed pickups. Follow record and metric drill-downs to filtered bookings or fleet. Confirm matching results for the same filters in the other client.
- [ ] Check the vehicle inspector, fleet type/availability filters, sorting and vehicle-to-booking navigation. Review narrow and wide layouts, keyboard focus, loading, empty states, confirmation and failed sign-in. Sign out and back in to confirm the record changes were saved.

### Windows Local Workspace

- [ ] Review Overview and Analytics with the supplied history. Check the 7/30/90-day filters, booked and completed values, starts, vehicle performance and queues. Open an overdue or due-today rental from a queue. Drill from a trend interval into the Rentals register and clear the resulting filter.
- [ ] Browse Gallery and Table. Search, change sorting, use availability/type filters, and inspect a vehicle. Review the full photograph and source. Add a realistic car or motorcycle, attach an approved local image, replace or restore its photo, change its rate and verify the changes after reopening. Use a new unit to exercise removal or retirement, and verify history protection on a vehicle with contracts.
- [ ] Open **Customers & reservations** from Rentals. Select a named profile and a free unit. Create a future reservation, verify the total and cancel it. Create another for today and convert it with a checkout condition. Try overlapping dates, an invalid date and an ineligible conversion.
- [ ] Use **New rental** for a different available vehicle. Confirm a quote with checkout inspection, extend an eligible contract after reviewing the added charge, and record the return condition. Confirm the status, availability, inspection and retained history. Archive a returned contract and confirm it remains in History.
- [ ] In Fleet schedule maintenance for an unoccupied vehicle, check it is unavailable on the maintenance dates and complete the maintenance record. Test the preventive check against an incompatible reservation or active rental.
- [ ] Open **Reports & settings**. Filter by date, vehicle and status. Export a CSV to a new file, check its totals and columns, keep the file local, and verify saving Fleet/report preferences persists. Restart, confirm records and settings survived, and verify the connected rental desk has its own records.
- [ ] With the Local Workspace closed, run the review backup and restore-candidate shortcuts in order. Check that the backup exists, the restore candidate is separate, and the active ledger reopens with the original state. Set aside an already generated candidate if repeating this check so the existing safeguard can protect it.

### Product and access decisions

- [ ] Accept or request changes to wording, visual polish, parity, data realism and ease of completing each role's work.
- [ ] Decide whether structured branch, pickup/return location or registration data is needed. Existing configuration uses internal fleet IDs, no location fields and no registration capture.
- [ ] In the web rental desk and Windows Connected, open **Accounts** as an administrator. Create a review account, copy the one-time setup link, set a password and sign in as the assigned role. Verify that the other client sees the same sessions. Issue a reset link, redeem it, and check that the old password, previous sessions and used link are refused. Change the role, deactivate and reactivate the account. Verify an agent or customer can manage their own sessions while account administration remains restricted.
- [ ] In **My account**, change your own email and password with the current credential. Verify the old sessions end and both clients accept the updated sign-in details. Check the Show and Hide controls in sign-in, setup and password change.
- [ ] Decide whether to evaluate passkeys, more flexible Local Workspace customer profiles, or human-readable references for new connected bookings. Current connected booking IDs retain their full request identity and Local Workspace reports use its own sequence.
- [ ] Decide whether the approved scope needs any new payments, deposits, invoices, profit/tax reporting, sync or extra fleet management in the connected service. The current build has no payments, no synchronisation between Local and Connected, no native customer sign-in and no connected vehicle creation/deletion.
- [ ] Record explicit owner acceptance or the changes required. Give release approval separately when ready. Installer visual review and final distribution remain paused during this acceptance.
