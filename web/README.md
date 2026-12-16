# RENTinMOTION connected platform

Run these commands from `web/` with Node.js 24 and npm.

```sh
npm ci --no-audit --no-fund
npm run db:local
npm run db:accounts
npm run dev
```

Open [http://127.0.0.1:8787](http://127.0.0.1:8787) and choose the customer or rental desk demo. For a synthetic review account, use an email and generated access key from `.local-access-keys.json`. The file is ignored by Git. `npm run db:accounts` reuses its values and targets local D1 only. Run `npm run typecheck` and `npm test` to verify the project. The tests create and migrate their own temporary D1 database.

| Method and path | Access |
| --- | --- |
| `GET /api/health`, `GET /api/catalogue` | Anonymous |
| `POST /api/auth/login` | Same-origin JSON `{ email, accessKey }`. Returns a browser session cookie. |
| `POST /api/auth/token` | Native-client JSON `{ email, accessKey }` over HTTPS. Returns an opaque bearer token. |
| `POST /api/auth/demo` | Same-origin JSON `{ experience }` with `customer` or `operations`. Returns a read-only demo session. |
| `GET /api/auth/session`, `POST /api/auth/logout` | Browser cookie or native bearer token. A successful logout revokes the session in D1. |
| `GET /api/bookings`, `GET /api/bookings/:id` | Staff see their workspace. Customers see their own records within it. |
| `GET /api/admin/summary` | Administrator only. |

Review accounts use generated 256-bit access keys and server-assigned roles. D1 stores SHA-256 digests of these randomly generated keys and session tokens. Browser sessions use secure, HTTP-only cookies with strict same-site handling. Review sessions last two hours and demo sessions last 15 minutes. Demo personas share an immutable synthetic sample workspace with independent, revocable sessions. Booking reads include a workspace check, and SQLite triggers guard overlapping writes within each workspace. The reservation and rental mutation endpoints are scheduled for a later macro.

The checked-in Wrangler configuration targets local D1. Hosted verification requires a separate preview configuration and synthetic-only D1 binding, following the [implementation contract](../docs/connected-platform/IMPLEMENTATION.md). The desktop still runs its existing offline application. The bearer endpoint is the boundary for the later native integration.

The six seed vehicles reuse IDs and rates from the [desktop portfolio catalogue](../portfolio/vehicles.txt). Model image attribution is recorded in the [portfolio source manifest](../assets/portfolio/source_manifest.json) and the [Honda CB500F source manifest](../catalogue_acquisition/batch09/source_manifest.json).
