# Macro 2 review checkpoint

**2026-12-16 · 35/100 accepted · +0 points.** P3 adds 15 possible points and P4 adds 20. Both web experiences are implemented and their visual acceptance is pending owner review. Application commit `a6f3b4c2b18e67f8253703e490fa77b40e6886b4`. Live `main` was `814953020ca3dec095f0477c852eb50ad9377a43` at resume. The accepted native desktop remains the v1 baseline. [Extension register](STATE.json)

## Shared visual system

- The owner directed the web interfaces to follow the accepted desktop design. The [mandatory design system](../design/RENTINMOTION_DESIGN_SYSTEM.md) applies the Royal Graphite tokens, Segoe UI, native lockup and icons, compact controls, semantic status pills and accepted model photos to both portals and sign-in. Baseline inspection used the accepted native source and the overview, vehicle and rental screenshots, with hashes verified against the [showcase media receipt](../showcase/media/MEDIA_RECEIPT.json). The native code is unchanged from the accepted application revision.
- Chrome review covered the customer landing page, fleet cards, sign-in and rental register at 1517 × 603 CSS pixels. At 433 CSS pixels the customer hero, sign-in and rental desk each stacked in one column. The document widths fit the viewport. Keyboard review confirmed visible input focus, sign-in navigation and booking selection. The compact review used DOM and layout measurements. Worker integration tests verified administrator writes with a synthetic role. The browser review used the read-only staff demo.
- This checkpoint supersedes the earlier customer colour direction. The [previous checkpoint](https://github.com/Sonkhe-Shongwe/RENTinMOTION/blob/f0ed13dd84fa23a570d9a3133fbbcb16368eb55a/docs/connected-platform/MACRO_2.md) retains the earlier design and verification evidence.

## P3 rental desk

- `/desk` adapts the [Royal Graphite rentals reference](../showcase/media/rentals.png) into a responsive register with fleet, booking filters, a vehicle and booking inspector, and role-appropriate actions. Rental agents can check out, return, and cancel reservations. Administrators can also edit daily rates and take vehicles out of service once their outstanding bookings are resolved. Public demo sessions remain read-only.
- Chrome showed both synthetic bookings, the empty search state, keyboard selection of Yamaha MT-07 with its dates, rate and customer, and the six-row fleet register. The write lifecycle was verified in Worker integration tests with synthetic review roles.

## P4 customer site

- `/` offers model-matched fleet browsing, vehicle type filters, dated quotes in ZAR, an authenticated reservation receipt, owner-scoped booking history, and cancellation before check-out through pickup day. The entry uses the desktop's accepted Ford Ranger reference and the shared reference-image treatment. [Desktop fleet image mapping](../design/VEHICLE_IMAGE_COVERAGE.tsv)
- Chrome verified a three-day Kia Picanto quote for R 930.00 at R 310.00 per day, motorcycle filtering, and a customer demo showing its own booking `D-1001`. The entry and quote controls fit the tested desktop viewport. The quote form was 358 CSS pixels wide at the compact viewport.

## Shared Worker and D1 evidence

- Windows 11 Pro x64, Node.js 24.22.0, Vite 8.4.4 and Wrangler 4.174.0. `npm run typecheck` and `npm run build` passed on the checkpoint source. `npm test` passed nine checks, including desktop token parity, all six model image mappings and the end-to-end lifecycle against isolated Wrangler D1. The suite verified ownership, negative role and origin checks, stale quote rejection, stored rates and vehicle names, retries, cancellation, check-out and return. Two concurrent requests for the same vehicle and dates yielded one reservation and one conflict. A second active rental was refused even for adjacent planned time ranges.
- `npm run db:local` applied migration `0004_web_operations.sql` in the existing local synthetic workspace. The Macro 2 work used local Workers and D1 emulation, with R0 additional cost. The Macro 1 hosted evidence remains historical. No hosted Macro 2 release was created. [Local startup and review-account instructions](../../web/README.md)
