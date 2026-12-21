# RENTinMOTION | Web application and API

The customer portal supports vehicle discovery, dated quotes and personal reservations. The rental desk brings together fleet performance, booking operations and return queues. Public access uses fictional rental records and is read-only. [Customer portal](https://rentinmotion-connected.sonkheshongwe.workers.dev/) · [Rental desk](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk)

## Architecture and reporting

React and TypeScript provide the customer and staff interfaces. Vite builds the static application, and a Cloudflare Worker serves it and its same-origin API. D1 stores accounts, sessions, fleet and bookings. The connected Windows application uses the same Worker summaries and filters.

From **Analytics**, choose a measure and interval, then **View bookings** to inspect the underlying records. The reporting dataset includes reservations, completed rentals and overdue returns. Booked and returned values measure rental commitments and completed contracts. [Reporting definitions](../docs/connected-platform/IMPLEMENTATION.md#administrator-reporting)

The customer portal, rental desk and sign-in follow the [Royal Graphite design system](../docs/design/RENTINMOTION_DESIGN_SYSTEM.md). Equivalent administrator flows are verified on both platforms.

## Local development

Run these commands from `web/` with Node.js 24 and npm.

```sh
npm ci --no-audit --no-fund
npm run db:local
npm run db:accounts
npm run dev
```

Open the [local customer portal](http://127.0.0.1:8787) or the [local rental desk](http://127.0.0.1:8787/desk). Select **Explore customer account** or **Explore rental desk** for read-only access. To verify write workflows, sign in with a local fictional account from `.local-access-keys.json`. The file is ignored by Git. `npm run db:accounts` reuses its values and targets local D1.

## API access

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

## Security and data integrity

Authorised fictional accounts use generated 256-bit access keys and server-assigned roles. D1 stores digests of the randomly generated keys and session tokens. Browser sessions use secure, HTTP-only cookies with strict same-site handling. Authorised sessions last two hours. Public sessions last 15 minutes and are independently revocable. The public workspace is read-only.

Rates are stored in ZAR minor units and locked into each reservation when it is created. Dates are interpreted as South African civil dates. Booking windows include pickup and exclude the return date, so adjacent reservations can coexist. SQLite guards overlapping writes within each workspace and prevents simultaneous check-outs of the same vehicle. A listed vehicle with active or outstanding reservations cannot be taken out of service until they are completed or cancelled.

## Verification

Run `npm run typecheck` and `npm test`. Tests create and migrate a temporary D1 database, verify session and role isolation, exercise bookings and reporting, and compare web design tokens and vehicle image references against the desktop sources.

## Deployment

The local Wrangler configuration targets local D1. The approved public deployment uses Cloudflare Workers Free and a separate D1 binding containing fictional records. The connected Windows application signs in to the same service through the token endpoint. [Cloudflare release record](../docs/connected-platform/MACRO_4.md#public-release-and-p7-acceptance) · [Windows setup](../docs/connected-platform/WINDOWS.md)

Model image attribution is recorded in the [fleet image manifest](../assets/portfolio/source_manifest.json) and the [Honda CB500F manifest](../catalogue_acquisition/batch09/source_manifest.json). [Radix MIT licence](public/radix-ui-license.txt) · [Recharts MIT licence](public/recharts-license.txt)
