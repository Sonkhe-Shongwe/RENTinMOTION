# RENTinMOTION

**A native vehicle rental management application built with C++17, Qt Quick and SQLite.**

Manage fleet availability, create bookings and oversee rental operations in a single desktop workspace. RENTinMOTION began as a university Qt Widgets project and evolved into a modern native desktop application with a QML interface and dedicated C++ application services.

![RENTinMOTION fleet overview](media/overview.png)

[Watch the 27-second demonstration](media/walkthrough.mp4?raw=true) · [Release notes](RELEASE_NOTES.md) · [Build instructions](../../README.md#build-from-source) · [Architecture](../ARCHITECTURE.md)

## What it demonstrates

| Area | Capabilities |
|---|---|
| Overview | Fleet readiness, overdue contracts, active bookings and booked-value summaries |
| Vehicles | Searchable 131-vehicle sample catalogue, gallery and table views, vehicle inspector |
| Rentals | Validated quotes, duplicate-booking prevention, booking confirmation, returns and contract history |
| Persistent sample workspace | Customer profiles, reservations, inspections, extensions, maintenance, fleet management |
| Reporting | Filtered operational summaries, CSV export, saved preferences and backup/restore-candidate workflows |

## Explore the interface

### Vehicles

![Vehicle catalogue and inspector](media/vehicles.png)

### Rentals

![Rental register and contract inspector](media/rentals.png)

### Reports

![Operational reporting dialogue](media/reports.png)

## Engineering

- C++17 domain and application services, Qt Quick/QML native UI, CMake build and SQLite persistence.
- Confirmation recalculates the quotation and rejects stale prices or unavailable vehicles. Successful returns restore availability while retaining contract history.
- The explicitly selected SQLite workspace uses integer-cent amounts, transactional updates and backup-first schema activation.
- Adaptive layouts, keyboard navigation, accessible labels and reduced-motion handling.

Verified application source: [35ff3e7](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/tree/35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df). Hosted Qt 6.8.3 tests passed 155/155 on Windows MSVC and 155/155 on Linux GCC. Local Windows Qt 6.10.2/MinGW package verification passed all eight checks on both the original relocated package and the separate distribution candidate. These results are engineering evidence, not a claim of commercial readiness or clean offline certification.

## Try it from source

Clone the [development repository](https://github.com/Sonkhe-Shongwe/RentalStudio-Development), open the root CMakeLists.txt in Qt Creator and select the 64-bit Qt 6 desktop kit, preset `rental-studio-local` and target `rental_studio_qtquick_spike`. See the [build guide](../../README.md#build-from-source) for required Qt components.

Search C001, choose the Toyota Corolla, book for three days, preview the quote, confirm with fictional customer details, then return the contract in Rentals and verify availability. Ordinary launch resets sample changes on exit; launch with `--persistent-sqlite-demo` for the separate persistent sample workspace.

## Scope and licensing

This is a local portfolio application with fictional records, not a commercial rental service. No live payment collection or real customer imports. Booked value represents contractual commitments, not payments. Vehicle photographs are model references, not actual fleet units. The video is an ordered native capture montage, not real-time performance footage.

Original owner-controlled code is MIT-licensed. [Licence](../../LICENSE) · [Third-party notices](../../THIRD_PARTY_NOTICES.md) · [Asset credits](../ASSET_CREDITS.md). The approved source-and-media edition is published in the [public portfolio](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem). The verified executable remains local.

Created by Sonkhe Phumelelo Shongwe.
