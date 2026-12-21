# RENTinMOTION

**Fleet and rental management for web and Windows**

RENTinMOTION brings the customer booking journey and the rental desk together. Customers compare vehicles, obtain date-based quotes and manage reservations. Rental teams track availability, manage handovers and returns, and investigate performance from the same booking records. The Windows application also offers an independent offline workspace.

[Download Windows 2.0.4](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip) · [Customer portal](https://rentinmotion-connected.sonkheshongwe.workers.dev/) · [Rental desk](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) · [Windows setup](docs/connected-platform/WINDOWS.md) · [Architecture](docs/ARCHITECTURE.md)

The public portals offer read-only access to fictional rental records. Vehicle photographs illustrate the models. Booked and returned contract values reflect rental agreements. The product has no payment processing.

![RENTinMOTION Windows fleet overview](docs/connected-platform/media/product-windows-connected-overview.png)

## Capabilities

| Workspace | Capabilities |
| --- | --- |
| Customer portal | Browse and filter vehicles, compare daily rates, calculate quotes for specific dates, and manage personal reservations with an authorised account. |
| Rental desk | Monitor booked value, recorded utilisation, upcoming pickups and overdue returns. Drill down from a reporting period or vehicle to the relevant bookings. Search, sort and filter the fleet and booking registers. Staff can check out, return and cancel bookings. Administrators can also manage daily rates and listings. |
| Windows Connected | Run the rental desk in the native Royal Graphite workspace. Booking operations and reporting use the same service as the web desk. |
| Windows Offline | Work independently with a 131-vehicle sample catalogue, booking and return workflows, contract history and local analytics. The local-storage option adds persistent customer and fleet records, reservations, inspections, extensions, maintenance, CSV exports and backup workflows. |

[Vehicle catalogue](docs/showcase/media/vehicles.png) · [Rental register](docs/showcase/media/rentals.png) · [Reporting](docs/showcase/media/reports.png) · [Windows walkthrough](docs/showcase/media/walkthrough.mp4?raw=true)

## Architecture and technology

- **Web** uses React, TypeScript and Vite. Cloudflare Workers serves the web application and same-origin API. Cloudflare D1 stores connected rental records, with versioned SQL migrations.
- **Windows** uses C++17, Qt Quick/QML and CMake. Connected mode uses the Worker API. The offline local-storage workspace uses SQLite and runs independently of the web service.
- **Interface** follows the shared [Royal Graphite design system](docs/design/RENTINMOTION_DESIGN_SYSTEM.md). Web and Windows use the same connected reporting definitions and booking filters.

[Architecture reference](docs/ARCHITECTURE.md) · [Web and API reference](web/README.md)

## Installation and deployment

For Windows 11 x64, [download the installer](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip), verify the [SHA-256 checksum](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/SHA256SUMS.txt) and follow the [setup guide](docs/connected-platform/WINDOWS.md). Setup supports per-user installation, integrity-checked updates and rollback. The [Windows release](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4) includes notes and corresponding third-party source.

For the web application, use Node.js 24 and the [local development guide](web/README.md#local-development). The public application runs on Cloudflare Workers Free using a dedicated fictional D1 dataset. [Production release and verification](docs/connected-platform/RELEASE.md)

### Build from source

Open the root `CMakeLists.txt` in Qt Creator, select a compatible Qt 6 desktop kit, and build the `rental_studio_qtquick_spike` target with the `rental-studio-local` preset. [Windows prerequisites and build verification](docs/connected-platform/WINDOWS.md#build-and-verify)

## Security and data integrity

The server enforces account roles and booking ownership. Public sessions are read-only and expire. Browser sessions use secure cookies, and Windows Connected uses a revocable token. Booking confirmation checks current rates and date availability. Recorded reservations retain their contracted rates, and the SQLite workspace stores monetary values in integer cents.

[Session and API details](web/README.md#security-and-data-integrity) · [Windows update integrity](docs/connected-platform/WINDOWS.md#install-and-maintain)

## Engineering quality

Automated tests cover pricing, booking conflicts, role isolation, reporting, desktop persistence, and recovery. The verified Windows update workflow checks installation, profile retention and rollback. The [testing guide](docs/TESTING.md) separates current verification from historical baselines.

[Windows and web verification](docs/connected-platform/PRODUCT_PRESENTATION.md) · [Desktop release history](docs/showcase/RELEASE_NOTES.md) · [Engineering records](START_HERE.md)

Original owner-controlled code is MIT-licensed. [Licence](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [Asset credits](docs/ASSET_CREDITS.md)

Created by Sonkhe Phumelelo Shongwe.
