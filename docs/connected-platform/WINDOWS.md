# Connected Windows local runbook

Use the existing Windows Qt 6.10.2 MinGW kit, CMake and Ninja. Set the Qt and matching compiler `bin` directories on `PATH`. Configure the `rental-studio-local` preset with your kit, then build it. The default desktop version is `2.0.3`. To build another version, pass a different `RIM_DESKTOP_VERSION` when configuring the same build directory and build again.

## Run the desk

From `web/`, apply local D1 migrations with `npm run db:local`, prepare the synthetic review accounts with `npm run db:accounts`, then serve `npm run dev`. Follow the [local web runbook](../../web/README.md) for prerequisites and recovery. Use the same Worker origin on both interfaces.

- Windows Connected mode uses `RENTinMOTION.exe --connected`. For the local Worker, enter `http://127.0.0.1:8787` and use a synthetic administrator or rental agent review account. Administrators open Fleet Overview, compare booked and returned contract value, recorded use and booking trends, and drill from any interval, vehicle or operational queue to the matching records. Staff can search, sort and filter Bookings and Fleet, and complete check-out, return and cancellation. Administrators can also edit the rate and listing status. Compare the [accepted web flows](MACRO_2.md#p3-rental-desk) with the Windows workspace.
- Launch the regular desktop for the offline demonstration, or select the separate Offline SQLite workspace shortcut for persistent fictional data. In either offline workspace, choose **Analytics** in the native navigation. Select a period to explore stored contract value and rental starts, review local return queues and open the filtered Rentals or Fleet register. Recorded utilisation is available in Connected mode, which uses the Worker service and has its own session.
- To verify a build or installed payload, run `node scripts/test-native-connected.mjs <exe> [capture.png]` from `web/`. The smoke test uses disposable D1 and review accounts. It books through the web API, checks the native summary and chart, drills to the record, checks out and returns on Windows, edits a daily rate and verifies both writes from the web API. It also checks the rental agent's restricted workspace. An optional image captures the signed-in QML view on the Windows desktop.
- Run `<exe> --offline-parity-smoke` to exercise the default offline launch with disposable records and no Worker connection. Set `RIM_OFFLINE_SMOKE_CAPTURE` to an absolute filename stem to save the native Overview and Analytics views from a visible Windows session.

## Install and maintain

Prepare a trusted local feed with [New-RENTinMOTION-Release.ps1](../../tools/connected-windows/New-RENTinMOTION-Release.ps1). Pass the native executable with `-Application`, its compiled version with `-Version`, your absolute or workspace-relative output path with `-Feed`, and the Qt deployment directory with `-QtBin`. Publish subsequent versions to the same trusted local feed for ordinary updates. The builder writes the release manifest after the payload and installer are ready.

Run `Install-RENTinMOTION.cmd` from that feed. The default is a per-user installation under `%LOCALAPPDATA%\RENTinMOTION\Connected`. Use the **RENTinMOTION Connected** Start menu folder for its three launch modes, version check, explicit update and rollback. [Management script](../../tools/connected-windows/Manage-RENTinMOTION.ps1)

The manager verifies SHA-256 for the archive and every packaged file before activation. It stages a separate version directory and atomically replaces the active version pointer. It preserves the existing offline profile and blocks incompatible schema declarations. Rollback verifies the previous payload and selects it on the next launch. The feed is local and trusted. Its hashes detect damage and do not attest to a remote publisher.

Use [Test-RENTinMOTION-Update.ps1](../../tools/connected-windows/Test-RENTinMOTION-Update.ps1) with `-InitialFeed`, `-UpdateFeed` and a new `-OutputDirectory` to exercise both compiled releases in an isolated installation and fictional SQLite workspace. Keep the generated Qt payloads in an ignored local build folder.
