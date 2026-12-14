# Royal Graphite | Professional polish implementation 229

Authority: DEC-053 and [polish contract](ROYAL_GRAPHITE_RELEASE_POLISH.md). Baseline: `437226b8810da9e9dba22b78048735d3a48bd28a`, [successful main CI](ROYAL_GRAPHITE_MAIN_CI_229.json). This is source implementation, not yet visual or native acceptance.

## RG-POL-01

Overview now reserves a stable 26 logical pixel right gutter for the 13-pixel scrollbar and clearance, retains the existing 1440 cap, and aligns the header with the actual content edges. Existing columns, card metrics, scroll/focus and data logic are unchanged. Native PA Overview tests now log scene geometry and reject clearance below 8 logical pixels, horizontal overflow or misalignment at both standard sizes and the existing minimum-size check when available. Existing test inventory and captures retained. Actual results pending automatic CI.

## RG-POL-02

| Surface | Revised wording |
|---|---|
| Header (persistent primary) | Local records saved; no SQLite implementation detail |
| Sidebar | Sample fleet or sample records/workspace, with the existing reset or persistence notice |
| Fleet add/edit photo and removal | Workspace-local saving and rental-history retention; no redundant fictional qualifier |
| Reservation | Use a sample customer profile; accessible name Customer profile; date/financial qualifiers retained |
| Reporting | Save reviewed report to a new CSV; explicit sample records and inclusive filters, not payments/revenue |
| Operations | Financial and maintenance date qualifiers retained without redundant fictional prefix |

Existing LIVE preview and opt-in isolated SQLite Lab labels, sample contact rules, fixture identifiers, underlying safeguards, money and reference-image disclosures remain intact. Startup smoke requires sample and reset disclosure without redundant fictional wording; persistent restart smoke checks the revised saved-record badge. No changes to controllers, data or business rules.

## Verification and limitations

Source-level exact unique replacements, changed-path scope, JSON/pointer checks and Git tree verification; native builds/tests and rendered capture review are pending. Full Python documentation validator was not run directly in the connector environment. No new accepted points or release grant. Preserve prior accepted main and Royal Graphite staged source; use existing LDW route if owner review requires it. No new downloads, manual dispatch or release packaging.
