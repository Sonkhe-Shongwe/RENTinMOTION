# Macro 2 review checkpoint

**2026-12-16 · 35/100 accepted · +0 points.** P3 adds 15 possible points and P4 adds 20. Both web experiences are implemented and their visual acceptance is pending owner review. Application commit `7992ba6430a6a22103ccc726b654a0e12ea59388`. Live `main` was `814953020ca3dec095f0477c852eb50ad9377a43` at resume. The accepted native desktop remains the v1 baseline. [Extension register](STATE.json)

## P3 rental desk

- `/desk` adapts the [Royal Graphite rentals reference](../showcase/media/rentals.png) into a responsive register with fleet, booking filters, a vehicle and booking inspector, and role-appropriate actions. Rental agents can check out, return, and cancel reservations. Administrators can also edit daily rates and take vehicles out of service once their outstanding bookings are resolved. Public demo sessions remain read-only.
- Chrome showed the searchable demo register, both synthetic bookings, keyboard selection of Yamaha MT-07 and its correct dates, rate and customer, and the six-row fleet register. The desktop review was 1517 CSS pixels wide. In the phone-size check the viewport reported 433 CSS pixels, with a 416-pixel document width and the fleet register visible. The write lifecycle was verified in Worker integration tests with synthetic review roles.

## P4 customer site

- `/` offers model-matched fleet browsing, vehicle type filters, dated quotes in ZAR, an authenticated reservation receipt, owner-scoped booking history, and cancellation before check-out through pickup day. The customer design uses a spruce and cream palette and reuses the existing Corolla Cross portfolio image. The source and image attribution can be reconstructed from Git. [Fleet source manifest](../../assets/portfolio/source_manifest.json)
- Chrome verified a three-day Kia Picanto quote at R310 per day, motorcycle filtering, and a customer demo showing only `D-1001`. Visual review corrected a four-line heading that moved the primary action out of view. Both lines and the action fit within the 1517 × 603 CSS-pixel viewport on the corrected build. The phone-size check reported a 433-pixel viewport, a 416-pixel document and a 389-pixel quote form container. Chrome's phone screenshot timed out after the measured layout check.

## Shared Worker and D1 evidence

- Windows 11 Pro x64, Node.js 24.22.0, Vite 8.4.4 and Wrangler 4.174.0. `npm run typecheck` and `npm run build` passed on the checkpoint source. `npm test` built the app and passed seven integration tests, including the new end-to-end lifecycle against an isolated Wrangler D1 database. The suite verified ownership, negative role and origin checks, stale quote rejection, stored rates and vehicle names, retries, cancellation, check-out and return. Two concurrent requests for the same vehicle and dates yielded one reservation and one conflict. A second active rental was refused even for adjacent planned time ranges.
- `npm run db:local` applied migration `0004_web_operations.sql` in the existing local synthetic workspace. The Macro 2 work used local Workers and D1 emulation, with R0 additional cost. The Macro 1 hosted evidence remains historical. No hosted Macro 2 release was created. [Local startup and review-account instructions](../../web/README.md)
