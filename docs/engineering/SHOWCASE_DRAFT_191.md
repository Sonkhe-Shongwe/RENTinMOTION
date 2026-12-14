# RENTinMOTION | Showcase draft (historical; not approved for publication)

**Historical editorial draft.** Use the [live continuation state](../../CONTINUATION_STATE.json) to establish current release/media identity before using any instructions below.

Source: `bdcdb5627b699fbaa44136c4666dee5fa8b1a2a1`. Provisional brand, accepted development baseline under DEC-043; frontend review under DEC-044 remains open. This is an editorial draft in the development repository, not a published README or distributed product.

## Proposed showcase README

RENTinMOTION is a native Windows vehicle rental portfolio application built with C++17, Qt Quick/QML and CMake. It demonstrates a complete fictional fleet and contract workflow: browse available vehicles, calculate a quote, confirm a booking, return the vehicle and retain rental history.

### Features

- KPI-first fleet overview, searchable gallery and table, selection inspector and model-matched reference photos.
- Quote validation, availability checks, booking and return lifecycle, contract history and distinct archive actions.
- Optional fictional SQLite workspace with fleet editing and retirement, generated customer profiles, reservations, extensions, inspections and maintenance.
- Filtered operational reports, CSV export, saved preferences and backup/restore-candidate workflows.
- Keyboard navigation, reduced-motion handling and adaptive workspace layouts.

The default demonstration resets on exit. Persistent operation is explicitly selected with `--persistent-sqlite-demo`; no real customer records, payments, cloud service or production deployment are supported. Booked value represents contractual commitments, not revenue collected.

### Demonstration

Proposed media: Overview, Vehicles, Rentals, and the optional persistent reporting dialog. The 27-second walkthrough shows the staged native sequence: overview, fleet, available Corolla, quote, booking, return, returned contract, history and restored availability. It is an ordered capture montage, not continuous real-time footage or measured performance. See [media evidence](REL_MEDIA_VERIFICATION_191.json) for exact bytes and provenance.

### Build and try locally

Use the development [build instructions](../../README.md#build-from-source): Qt 6 desktop kit including Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG; select the `rental-studio-local` CMake preset and build the `rental_studio_qtquick_spike` target. Existing hosted validation uses Qt 6.8.3; owner-local QA uses Qt 6.10.2 MinGW.

In Vehicles, search C001, select the Corolla, choose Book selected vehicle, set three days and preview a quote. Enter Demo Customer and 0000000000 and confirm. In Rentals, select the new contract, choose Return selected rental and confirm. Observe restored availability and History. Do not present the portable package as available until REL-01 is accepted.

### Engineering and credits

C++ domain services separate pricing, availability and rental rules from the QML interface; SQLite supports transactional fictional persistence. The accepted source passed 155 native tests on each hosted OS and owner practical integrated review; see [acceptance evidence](E4_FINAL_ACCEPTANCE_189.json), [architecture](../ARCHITECTURE.md) and [asset credits](../ASSET_CREDITS.md). No numerical accessibility certification or physical FPS/input-latency certification is claimed.

## Curator staging instructions

Use the exact run 149 [screenshot archive](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49114549671/artifacts/16675959599) and [journey archive](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49114549671/artifacts/16675924874). Verify the archive SHA-256 and member identities against the evidence JSON; copy the selected PNG members without re-encoding. For the video, extract the 54 JPEG members in lexicographic filename order to consecutively numbered files and apply the recorded FFmpeg command with an available encoder; tool-version changes may change MP4 bytes, so record new hash and decode verification rather than claiming byte identity. This is an engineering retrieval route, not a request for the owner to download archives. Preserve original media and existing showcase until approval.

Before promotion: place final media in the approved target only, ensure final candidate and captures use the same approved source, replace development-only relative links with verified target links, check the actual packaged launch and final notices, and obtain explicit identity/publication authorization. No application redistribution license chosen; do not infer rights from public repository visibility. Draft selection and wording are engineering choices, not new owner decisions.
