# Macro 2 review checkpoint

**2026-12-17 · 35/100 accepted · +0 points.** P3 has 0/15 accepted and P4 has 0/20 accepted pending owner visual sign-off. Both phases are implemented and technically verified. Application commit `32eeef7aa8b82bca810f8f96e712eadbcc69ce71`. Live `main` was `814953020ca3dec095f0477c852eb50ad9377a43` at resume. [Extension register](STATE.json)

## Shared visual system

- The owner authorised a comprehensive redesign within Royal Graphite. The updated [design system](../design/RENTINMOTION_DESIGN_SYSTEM.md) preserves the identity, token parity, and local model imagery while allowing role-specific layout. Both routes use the graphite and paper sign-in treatment with explicit read-only demo entry. The accepted native code, Worker, D1 schema, access rules and deployment settings are unchanged.
- The Chromium review covered 1280 × 720 and 390 × 844 CSS-pixel viewports. It verified visible keyboard focus in the access form, stacked sign-in and inspector layouts at 390 pixels, and no document overflow. Browser captures were shown during review. The source-pinned preview and synthetic fixtures reproduce those views through the [local review route](../../web/README.md). The captures are in the review conversation.
- The lazy-loaded [Radix Alert Dialog](https://www.radix-ui.com/primitives/docs/components/alert-dialog) replaces the separate customer inline and staff browser confirmations. In an isolated local browser harness with simulated responses, initial focus landed on Keep booking, Tab wrapped inside the dialog, Escape restored trigger focus, and a failed cancellation allowed a successful retry and focus return to the heading. Actual authenticated writes were verified against Worker and D1. [MIT licence supplied with the web app](../../web/public/radix-ui-license.txt)
- The [2026-12-16 checkpoint](https://github.com/Sonkhe-Shongwe/RENTinMOTION/blob/f8c29ee71b4be60bb10c378bfb214026cd737c09/docs/connected-platform/MACRO_2.md) preserves the previous layout, desktop reference provenance and verification.

## P3 rental desk

- `/desk` adapts the [Royal Graphite rentals reference](../showcase/media/rentals.png) with a workspace rail, operational metrics that open register filters, a labelled chart calculated from loaded bookings, and searchable booking and fleet registers. The adjacent inspector gives way to a stacked, focusable detail panel at compact widths. Existing rental agent actions and administrator fleet and rate controls remain available through their authorised review accounts.
- Chromium verified two reservations in the status summary, the overdue shortcut and empty-state reset, keyboard selection of Yamaha MT-07, and a fleet search that returned Honda CB500F alone. At 390 pixels the booking table fit its 341-pixel container, and row selection focused the correct inspector. Browser review used the read-only staff demo.

## P4 customer site

- `/` features the accepted Ford Ranger reference, an entry quote form, and a searchable, sortable fleet. A selection focuses pickup, a quote presents the selected model and exact rental dates alongside the total, and booking history and cancellation remain scoped to the signed-in customer. [Desktop fleet image mapping](../design/VEHICLE_IMAGE_COVERAGE.tsv)
- Chromium verified motorcycle sorting by descending daily rate, empty search and clearing, selecting Kia Picanto, same-day validation, a three-day quote for R 930.00, and clearing the quote on a date edit. The customer demo showed only `D-1001` with read-only controls.

## Shared Worker and D1 evidence

- Windows 11 Pro x64, Node.js 24.22.0, Vite 8.4.4 and Wrangler 4.174.0. `npm run typecheck` and `npm test` passed, including the production build and all nine checks. The suite covers desktop token parity, all six image mappings, role and record isolation, and the availability, cancellation, check-out, return and administrator write paths against isolated Wrangler D1.
- Vite reports a non-blocking warning about the Radix module-level `use client` directives in the browser-only bundle. The built entry JavaScript is 78.84 kB gzip, and the separate dialog chunk is 14.94 kB gzip. The licence served successfully from the local Worker. The existing synthetic D1 workspace still reported six catalogue vehicles. The redesign used local Workers and D1, with R0 additional cost. No hosted Macro 2 release was created. [Local startup and review-account instructions](../../web/README.md)
