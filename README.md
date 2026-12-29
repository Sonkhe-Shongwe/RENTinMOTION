# RENTinMOTION

RENTinMOTION is a vehicle rental and fleet management application for Windows and the web. Customers can check availability and get a quote for their dates. Rental teams use the same booking records to manage reservations, handovers, returns and fleet availability.

[Try the customer portal](https://rentinmotion-connected.sonkheshongwe.workers.dev/) · [Explore the Rental Desk](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) · [Download Windows 2.1.1](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/RENTinMOTION-2.1.1-Windows-x64.msi)

![Windows Connected Workspace showing fleet availability, overdue returns and upcoming pickups](docs/connected-platform/media/product-windows-connected-overview-2.1.0.png)

Windows fleet overview · [See the web analytics screen](docs/connected-platform/media/product-web-rental-analytics.png)

## Capabilities

- **Customer portal** — Browse vehicles, request date-based quotes, and reserve or cancel with an authorised account.
- **Rental Desk** — Track pickups and overdue returns, check vehicles out and back in, manage rates and listings, and drill from reporting into bookings. Staff can use the desk in the browser or Windows Connected Workspace.
- **Windows Local Workspace** — Manage a separate fleet and rental ledger with inspections, maintenance, reports, CSV export and backups.

## Architecture

| Client or service | Technology and responsibility |
| --- | --- |
| Web | React, TypeScript and Vite for the customer portal and Rental Desk. |
| Connected service | Cloudflare Workers and D1. One HTTPS API owns booking transitions, account roles and reporting for both connected clients. |
| Windows | C++17, Qt Quick/QML and CMake. Connected Workspace uses the shared API. Local Workspace uses a separate per-user SQLite database. |

Booking confirmation validates current availability and rates. Storage constraints prevent overlapping reservations, and saved contracts retain their original daily rate. [Architecture and source map](docs/ARCHITECTURE.md)

## Install and verify

On Windows 11 x64, verify the [MSI checksum](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/SHA256SUMS.txt) and follow the [Windows setup guide](docs/connected-platform/WINDOWS.md). Open **RENTinMOTION** for Connected Workspace or **RENTinMOTION - Local Workspace** for the device's own records.

CTest covers native domain rules, SQLite persistence and Qt workflows. Worker integration tests use an isolated D1 database. Playwright covers the customer journey, staff workflow and account permissions. Release verification exercised MSI installation and upgrades, profile preservation and a booking shared between web and Windows. [Testing guide](docs/TESTING.md) · [2.1.1 release and evidence](docs/connected-platform/RELEASE.md)

## Limitations

The public portals use fictional rental records and are read-only. Reporting shows contract values. Payment processing is outside the application's scope. Local Workspace records stay on the device, and Connected Workspace requires the hosted service. The Windows installer is unsigned.

[Documentation](docs/README.md) · [Licence](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [Asset credits](docs/ASSET_CREDITS.md)

Created by Sonkhe Phumelelo Shongwe.
