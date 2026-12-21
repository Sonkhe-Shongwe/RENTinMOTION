# RENTinMOTION | Architecture

RENTinMOTION has two data boundaries. The connected service uses Cloudflare Workers and D1. The customer portal, web rental desk and Windows Connected workspace call the shared API. Qt Quick renders the independent offline workspace, with C++ application services handling pricing, availability and changes to rental records. The persistent offline workspace stores records in local SQLite. [Connected service and API](../web/README.md) · [Windows setup](connected-platform/WINDOWS.md)

| Area | Entry point |
| --- | --- |
| Navigation, workspaces and dialogs | [Main.qml](../spikes/qtquick_p2/Main.qml) |
| Fleet and rental services | [Application layer](../src/application) |
| Rental rules and local storage | [rentalsystem.cpp](../rentalsystem.cpp) |
| SQLite transactions and constraints | [sqlite_repository.h](../src/application/p7_sandbox/sqlite_repository.h) |
| Primary repository adapter | [sqlite_application_repository.h](../src/application/e2/sqlite_application_repository.h) |
| Reporting and workspace preferences | [operations_report.h](../src/application/e2/operations_report.h) · [report_controller.h](../spikes/qtquick_p2/report_controller.h) |

## Booking and return

The booking service recalculates the quote when the user confirms it. For example, a three-day quote at R 450 per day totals R 1,350. If the rate changes to R 500 before confirmation, the old quote is rejected. A fresh preview shows R 1,500. The regression test checks that the rejected quote leaves the vehicle available and creates no rental record. [Confirmation service](../src/application/rental_confirm_service.cpp) · [Regression test](../tests/p3_rental_confirm_tests.cpp)

The app shows a booking confirmation after the save succeeds. A return releases the vehicle and keeps the contract in History. Archiving is a separate action.

## Local data

Offline workspaces use fictional data. Each launch option selects its own storage mode.

| Launch argument | Storage and purpose |
| --- | --- |
| None | Offline workspace using temporary text records and QSaveFile. Changes reset on exit. |
| `--persistent-fictional-demo` | Separate persistent legacy sample records. |
| `--persistent-sqlite-demo` | Explicit primary SQLite workspace under Qt's AppLocalDataLocation, with backup-first v1/v2/v3 activation, exact integer cents, and the shared native interface. |
| `--p7-fictional-sql-lab` | Separate temporary SQLite Lab, selected from the sidebar; not the primary workspace. |
| `--persistent-sqlite-backup` / `--persistent-sqlite-restore-candidate` | Separate recovery commands; do not activate a new schema or silently replace the live ledger. |

The primary workspace is fictional only. Its verified expanded operations include fleet editing/retirement, generated customer profiles, reservations, extensions, checkout/return inspections, maintenance, filtered operations reports, explicit new local CSV export and independently saved report/Fleet preferences. Booked commitments are not payments or revenue. The legacy demo retains its original decimal-rate behavior; the SQLite ledger stores authoritative monetary amounts in integer cents. The primary workspace has no real customer import or cloud dependency.

Detailed contracts: [primary persistence](engineering/E2_PRIMARY_PERSISTENCE_PROPOSAL.md), [approved expanded operations](engineering/E3_EXPANDED_OPERATIONS_PROPOSAL.md), [reservations](engineering/E3_RESERVATION_CONTRACT.md), [extensions and maintenance](engineering/E3_OPERATIONS_CONTRACT.md), [reports and preferences](engineering/E3_REPORTING_CONTRACT.md). See [continuation state](../CONTINUATION_STATE.json) for current verification and remaining acceptance gates.

## Interface

Gallery and Table share the same vehicle selection. Rentals tracks the selected contract by ID across filters. The interface provides keyboard navigation, accessible labels and reduced-motion handling. See [asset credits](ASSET_CREDITS.md) for the vehicle reference photos.
