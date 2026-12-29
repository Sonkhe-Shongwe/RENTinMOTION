# RENTinMOTION | Architecture

RENTinMOTION has two data boundaries. The connected service uses Cloudflare Workers and D1. The customer portal, web rental desk and Windows Connected Workspace call the shared API. Qt Quick renders Local Workspace, whose C++ application services handle pricing, availability and changes to rental records. Local Workspace stores records in a per-user SQLite database. [Connected service and API](../web/README.md) · [Windows setup](connected-platform/WINDOWS.md)

| Area | Entry point |
| --- | --- |
| Customer and staff interfaces | [React application](../web/src) |
| Connected API, access rules and reporting | [Worker](../web/worker/index.ts) · [D1 migrations](../web/migrations) |
| Desktop HTTPS client | [ConnectedClient](../spikes/qtquick_p2/connected_client.cpp) |
| Navigation, workspaces and dialogs | [Main.qml](../spikes/qtquick_p2/Main.qml) |
| Fleet and rental services | [Application layer](../src/application) |
| Rental rules and local storage | [rentalsystem.cpp](../rentalsystem.cpp) |
| SQLite transactions and constraints | [sqlite_repository.h](../src/application/p7_sandbox/sqlite_repository.h) |
| Primary repository adapter | [sqlite_application_repository.h](../src/application/e2/sqlite_application_repository.h) |
| Reporting and workspace preferences | [operations_report.h](../src/application/e2/operations_report.h) · [report_controller.h](../spikes/qtquick_p2/report_controller.h) |

## Booking and return

The connected Worker validates the quote and records the agreed rate at reservation time. D1 checks overlapping reservations and checkout state when writes commit. The web and Windows clients read from the same booking and reporting endpoints. [Connected booking operations](../web/worker/operations.ts)

The booking service recalculates the quote when the user confirms it. For example, a three-day quote at R 450 per day totals R 1,350. If the rate changes to R 500 before confirmation, the old quote is rejected. A fresh preview shows R 1,500. The regression test checks that the rejected quote leaves the vehicle available and creates no rental record. [Confirmation service](../src/application/rental_confirm_service.cpp) · [Regression test](../tests/p3_rental_confirm_tests.cpp)

The app shows a booking confirmation after the save succeeds. A return releases the vehicle and keeps the contract in History. Archiving is a separate action.

## Local data

Local Workspace uses fictional data. Program files and per-user records have separate lifecycles.

| Launch argument | Storage and purpose |
| --- | --- |
| None or `--connected` | Rental operations through the shared HTTPS Worker API. |
| `--local` | Persistent SQLite profile under Qt's AppLocalDataLocation, with backup-first v1/v2/v3 activation and exact integer cents. |
| `--persistent-sqlite-demo` | Compatibility alias for older Local Workspace shortcuts. |
| `--persistent-fictional-demo` / `--p7-fictional-sql-lab` | Internal compatibility modes for the original text profile and the SQLite Lab. |
| `--persistent-sqlite-backup` / `--persistent-sqlite-restore-candidate` | Separate recovery commands; do not activate a new schema or silently replace the live ledger. |

Local Workspace offers fleet editing and retirement, fictional customer profiles, reservations, extensions, checkout and return inspections, maintenance, filtered operations reports, local CSV export, and saved reporting and Fleet preferences. Booked commitments are distinct from payments and revenue. The SQLite ledger uses integer cents and operates independently of the connected service.

The engineering records cover [persistence](engineering/E2_PRIMARY_PERSISTENCE_PROPOSAL.md), [reservations](engineering/E3_RESERVATION_CONTRACT.md), [extensions and maintenance](engineering/E3_OPERATIONS_CONTRACT.md), and [reports and preferences](engineering/E3_REPORTING_CONTRACT.md). [Current release verification](connected-platform/RELEASE.md)

## Interface

Gallery and Table share the same vehicle selection. Rentals tracks the selected contract by ID across filters. The interface provides keyboard navigation, accessible labels and reduced-motion handling. Vehicle photography is illustrative. [Asset credits](ASSET_CREDITS.md)
