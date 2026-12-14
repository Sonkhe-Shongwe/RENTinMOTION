# RENTinMOTION | Royal Graphite release notes

**Status:** source-and-media portfolio release published under DEC-056; no public executable distribution.

## Highlights

- Native Royal Graphite interface with Overview, Vehicles and Rentals workspaces.
- 131-vehicle fictional catalogue with 70 reference-image assets.
- End-to-end quotation, booking, cancellation, return and contract-history workflows.
- Separate persistent SQLite sample workspace, expanded operational workflows, reporting and recovery commands.
- Adaptive navigation, keyboard interaction and reduced-motion handling.

## Verified baseline

Application commit [35ff3e7](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/tree/35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df). Hosted [run 212](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49405833213) passed 155/155 tests on each of Windows and Linux. Local Qt 6.10.2 MinGW distribution verification passed ordinary startup and eight functional checks with unchanged executable identity. Thirteen unused profiling DLLs were excluded and no retained PE imported them. See [exact distribution evidence](../engineering/ROYAL_GRAPHITE_DISTRIBUTION_VERIFIED_239.json).

The four native screenshots and 27-second H.264 montage are reproduced from the exact approved application run. [Media provenance](../engineering/ROYAL_GRAPHITE_RELEASE_MEDIA_231.json).

## Known limitations

Fictional records only, normal launch resets on exit, persistent SQLite mode is explicit. Booked values are not collected payments. No independent clean offline Windows or high-DPI certification. Optional Firebird, Mimer, Oracle and PostgreSQL driver clients are not bundled or demonstrated. No claim of full third-party binary redistribution clearance; the verified executable remains local. [Public portfolio](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem) is the approved publication; the verified executable remains local.

[Showcase README](README.md) · [Original-code MIT licence](../../LICENSE) · [Third-party notices](../../THIRD_PARTY_NOTICES.md) · [Asset credits](../ASSET_CREDITS.md)
