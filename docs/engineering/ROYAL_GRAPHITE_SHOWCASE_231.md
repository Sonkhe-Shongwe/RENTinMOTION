# RENTinMOTION | Royal Graphite showcase draft (unpublished)

Source: `35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df`; approved presentation under DEC-054. [Native verification](ROYAL_GRAPHITE_POLISH_VERIFICATION_230.json) and [final media manifest](ROYAL_GRAPHITE_RELEASE_MEDIA_231.json). This is a private-in-purpose editorial staging draft in the development repository, not an approved public release or final brand decision.

## Proposed showcase README

RENTinMOTION is a native Windows vehicle rental portfolio application built with C++17, Qt Quick/QML, CMake and SQLite. It combines an operational fleet dashboard, a searchable model-reference vehicle catalogue and a contract register with practical booking and return workflows.

### What it demonstrates

- Fleet availability, active contracts, overdue activity and booked-value summaries.
- A searchable 131-vehicle sample catalogue with gallery/table views, model-reference photography and a selection inspector.
- Quote validation, availability checks, bookings, returns and contract history.
- Explicitly selected local SQLite sample workspace: fleet editing and retirement, customer profiles, reservations, extensions, inspections, maintenance, CSV reporting, preferences and backup/restore-candidate workflows.
- Adaptive layouts, keyboard navigation and reduced-motion handling.

Ordinary launch resets changes on exit. The separate `--persistent-sqlite-demo` mode saves sample records locally. No real customer records, payment processing or commercial deployment; booked values are contractual commitments, not collected payments. Vehicle images are model references, not photographs of actual rental units.

### Media

Use the four selected original native PNGs and the 27-second, nine-stage capture montage from the [media manifest](ROYAL_GRAPHITE_RELEASE_MEDIA_231.json). The walkthrough is ordered staged captures, not real-time footage or a performance benchmark. Target media paths and portable download links are deliberately withheld until durable placement and release verification.

### Build and try

[Development build instructions](../../README.md#build-from-source). Qt 6 desktop kit with Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG; CMake preset `rental-studio-local`; build target `rental_studio_qtquick_spike`. Hosted Qt 6.8.3 validation passed 155 native tests on each of Linux GCC and Windows MSVC; no claim of clean offline release acceptance yet.

Search C001 in Vehicles, select the Toyota Corolla, choose Book selected vehicle, set three days and preview a quote. Use sample customer/contact details, confirm the booking, select the new contract in Rentals, return it and confirm restored availability and history.

[Architecture](../ARCHITECTURE.md) · [Asset credits](../ASSET_CREDITS.md). The portable executable and notices must be verified before a distribution link is offered.

## Curator staging

Pin all media and source to the above revision. Preserve exact original captures, the reproduced video provenance, final executable and package manifest. Verify target-relative links after authorised placement. No edits to the separate showcase, tags, releases or public distribution until the owner explicitly authorizes them.
