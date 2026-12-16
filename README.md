# RENTinMOTION

**A native vehicle rental management application built with C++17, Qt Quick and SQLite.**

Manage fleet availability, create bookings and oversee rental operations in a single desktop workspace. RENTinMOTION began as a university Qt Widgets project and evolved into a modern native desktop application with a QML interface and dedicated C++ application services.

![RENTinMOTION fleet overview](docs/showcase/media/overview.png)

[Watch the 27-second demonstration](docs/showcase/media/walkthrough.mp4?raw=true) · [Release notes](docs/showcase/RELEASE_NOTES.md) · [Build instructions](#build-from-source) · [Architecture](docs/ARCHITECTURE.md)

## What it demonstrates

| Area | Capabilities |
|---|---|
| Overview | Fleet readiness, overdue contracts, active bookings and booked-value summaries |
| Vehicles | Searchable 131-vehicle catalogue, gallery and table views, vehicle inspector |
| Rentals | Validated quotes, duplicate-booking prevention, booking confirmation, returns and contract history |
| Persistent workspace | Customer profiles, reservations, inspections, extensions, maintenance, fleet management |
| Reporting | Filtered operational summaries, CSV export, saved preferences and backup/restore-candidate workflows |

## Explore the interface

### Vehicles

![Vehicle catalogue and inspector](docs/showcase/media/vehicles.png)

### Rentals

![Rental register and contract inspector](docs/showcase/media/rentals.png)

### Reports

![Operational reporting dialogue](docs/showcase/media/reports.png)

## Engineering

- C++17 domain and application services, Qt Quick/QML native UI, CMake build and SQLite persistence.
- Confirmation recalculates the quotation and rejects stale prices or unavailable vehicles. Successful returns restore availability while retaining contract history.
- The explicitly selected SQLite workspace uses integer-cent amounts, transactional updates and backup-first schema activation.
- Adaptive layouts, keyboard navigation, accessible labels and reduced-motion handling.

Verified application source: `35ff3e7` ([native verification](docs/engineering/ROYAL_GRAPHITE_POLISH_VERIFICATION_230.json)). [Application services](src/application) · [QML interface](spikes/qtquick_p2) · [Tests](tests). Hosted Qt 6.8.3 tests passed 155/155 on Windows MSVC and 155/155 on Linux GCC. Local Windows Qt 6.10.2/MinGW package verification passed all eight checks on both the original relocated package and the separate distribution candidate. These results are engineering evidence, not a claim of commercial readiness or clean offline certification.

## Build from source

1. Clone this repository and open the root `CMakeLists.txt` in Qt Creator.
2. Select a compatible 64-bit Qt 6 desktop kit with Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG. The hosted verification uses Qt 6.8.3; the local Windows package was verified with Qt 6.10.2 and MinGW 13.1.0.
3. Select the `rental-studio-local` CMake preset and build and run `rental_studio_qtquick_spike`. The original Qt Widgets target, `VehicleRentalSystem_A3`, remains available as the historical baseline.

[Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md) · [CMake presets](CMakePresets.json)

## Try a rental

1. In **Vehicles**, search for `C001`, select the Toyota Corolla and choose **Book selected vehicle**.
2. Set the duration to three days, select **Preview quote**, then confirm using sample customer details.
3. In **Rentals**, select the new contract, choose **Return selected rental** and confirm the return. The contract appears in History and the Corolla becomes available again.

Ordinary launch resets changes on exit. Launch with `--persistent-sqlite-demo` to retain records in a separate local SQLite workspace.

## Scope and licensing

The desktop application uses sample data for demonstration. It does not process live payments or import real customer records. Booked value represents contractual commitments, not payments. Vehicle photographs are model references, not actual fleet units. The video is an ordered montage of native application captures.

Original owner-controlled code is MIT-licensed. [Licence](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [Asset credits](docs/ASSET_CREDITS.md). This is a source-and-media portfolio release; the verified Windows executable is retained locally and is not distributed publicly.

## Project history and documentation

The complete current application, media and development history are maintained here. [Engineering verification](docs/engineering/RENTINMOTION_FINAL_RELEASE_243.md) · [Media provenance](docs/showcase/media/MEDIA_RECEIPT.json) · [Development documentation](START_HERE.md).

Created by Sonkhe Phumelelo Shongwe.
