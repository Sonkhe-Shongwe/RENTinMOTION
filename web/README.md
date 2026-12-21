# RENTinMOTION connected platform

The live portfolio offers a fictional vehicle catalogue and a read-only operations workspace. Select **Open customer demo** or **Open rental desk demo** to explore with a synthetic session. [Customer experience](https://rentinmotion-connected.sonkheshongwe.workers.dev/) · [Rental desk experience](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) · [Release verification](../docs/connected-platform/MACRO_4.md#public-release-and-p7-acceptance)

## Local development

Run these commands from `web/` with Node.js 24 and npm.

```sh
npm ci --no-audit --no-fund
npm run db:local
npm run db:accounts
npm run dev
```

Open the [customer site](http://127.0.0.1:8787) or the [rental desk](http://127.0.0.1:8787/desk). Both sites offer a read-only demo. Use an email and generated access key from `.local-access-keys.json` to exercise write workflows as a synthetic review account. The file is ignored by Git. `npm run db:accounts` reuses its values and targets local D1 only. Run `npm run typecheck` and `npm test` to verify the project. The tests create and migrate their own temporary D1 database.

| Method and path | Access |
| --- | --- |
| `GET /api/health`, `GET /api/catalogue` | Anonymous |
| `POST /api/auth/login` | Same-origin JSON `{ email, accessKey }`. Returns a browser session cookie. |
| `POST /api/auth/token` | Native-client JSON `{ email, accessKey }` over HTTPS. Returns an opaque bearer token. |
| `POST /api/auth/demo` | Same-origin JSON `{ experience }` with `customer` or `operations`. Returns a read-only demo session. |
| `GET /api/auth/session`, `POST /api/auth/logout` | Browser cookie or native bearer token. A successful logout revokes the session in D1. |
| `GET /api/bookings`, `GET /api/bookings/:id` | Staff see their workspace. Customers see their own records within it. |
| `GET /api/admin/summary` | Administrator only. |
| `GET /api/staff/insights?days=30` | Administrator and the read-only operations demo, scoped to their workspace. Periods are 7, 30 or 90 days. |
| `GET /api/staff/bookings` | Staff register with server-side filtering, sorting and pagination. Filters include `q`, `status`, `vehicle`, `from`, and `through`. Use `sort`, `order` and `page` to choose the ordering and page. |
| `GET /api/quote?vehicleId=…&pickup=…&returnDue=…` | Anonymous or signed-in. Dates are `YYYY-MM-DD`. |
| `POST /api/bookings` | Customer review account. Supply the quote's `vehicleId`, `pickup`, `returnDue`, `dailyRateCents`, and a new UUIDv4 `requestId`. Reuse the ID when retrying the same request. |
| `POST /api/bookings/:id/cancel` | Staff or the booking's owner through a review account. Owner cancellation is available until or on pickup day before check-out. |
| `POST /api/bookings/:id/check-out`, `POST /api/bookings/:id/return` | Staff review account. Check-out is available from pickup through the day before return. |
| `GET /api/staff/fleet`, `PATCH /api/staff/fleet/:id` | Staff can view the fleet. Administrators can set `dailyRateCents` and `listed`. |

Review accounts use generated 256-bit access keys and server-assigned roles. D1 stores SHA-256 digests of these randomly generated keys and session tokens. Browser sessions use secure, HTTP-only cookies with strict same-site handling. Review sessions last two hours and demo sessions last 15 minutes. Demo personas share an immutable synthetic sample workspace with independent, revocable sessions.

Rates are stored in ZAR minor units and locked into each reservation when it is created. Dates are interpreted as South African civil dates. Booking windows include pickup and exclude the return date, so adjacent reservations can coexist. SQLite guards overlapping writes within each workspace and prevents simultaneous check-outs of the same vehicle. A listed vehicle with active or outstanding reservations cannot be taken out of service until they are completed or cancelled.

The checked-in Wrangler configuration targets local D1. The portfolio release uses a separate Cloudflare configuration and a synthetic-only D1 binding. The Windows desktop uses the bearer endpoint from its explicit Connected launch. [Implementation contract](../docs/connected-platform/IMPLEMENTATION.md) · [Local Windows runbook](../docs/connected-platform/WINDOWS.md)

The six seed vehicles reuse IDs and rates from the [desktop portfolio catalogue](../portfolio/vehicles.txt). Model image attribution is recorded in the [portfolio source manifest](../assets/portfolio/source_manifest.json) and the [Honda CB500F source manifest](../catalogue_acquisition/batch09/source_manifest.json).

The customer portal, rental desk and sign-in share the mandatory [RENTinMOTION design system](../docs/design/RENTINMOTION_DESIGN_SYSTEM.md). The test suite checks the web tokens and catalogue image references against the accepted desktop sources.

Use the customer demo to review fleet search and sorting, a dated quote and private booking history. In the rental desk demo, the metric buttons open the relevant register filters. Both demos are read-only. Use a local synthetic review account to exercise confirmation and write actions. The web bundles Radix Alert Dialog separately from the landing experience. [Radix MIT licence](public/radix-ui-license.txt)

On `/desk`, select **Open rental desk demo** to review Overview, Analytics, Bookings and Fleet. Migration `0005_demo_reporting.sql` adds synthetic reporting samples relative to its application date in the demo workspace. Choose a chart measure and interval, then **View bookings** to inspect the matching records. The underlying date windows and metric definitions are in the [administrator reporting contract](../docs/connected-platform/IMPLEMENTATION.md#administrator-reporting). [Recharts MIT licence](public/recharts-license.txt)

Web and connected Windows consume the same Worker reporting summaries, chart intervals and record filters. Check equivalent flows and rendered evidence on both platforms for future administrator changes. [Administrator parity requirements](../docs/connected-platform/IMPLEMENTATION.md#administrator-reporting)
