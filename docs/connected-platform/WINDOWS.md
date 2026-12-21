# RENTinMOTION | Windows setup and operation

RENTinMOTION for Windows offers a connected rental desk and an independent offline workspace. The public package was verified on Windows 11 x64. The packaged workspaces use fictional rental records.

## Download and install

1. Download the [Windows 2.0.4 installer ZIP](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip) and [SHA-256 checksums](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/SHA256SUMS.txt).
2. From the download folder, run `Get-FileHash .\RENTinMOTION-2.0.4-Windows-x64.zip -Algorithm SHA256` in PowerShell and compare it with the installer entry in `SHA256SUMS.txt`.
3. Extract the outer ZIP and run `Install-RENTinMOTION.cmd`. Keep the setup scripts, `channel.json` and inner ZIP in the same local folder. Open **RENTinMOTION Connected** from Start.

The application and installer scripts are unsigned. Follow your organisation's Windows security and PowerShell policy. The [release notes](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4) cover security disclosures and the source companion. [Distribution notices](WINDOWS_DISTRIBUTION_NOTICES.md)

## Choose a workspace

- **Connected rental desk** uses `RENTinMOTION.exe --connected`. Enter the service address and the email and access key assigned to an administrator or rental agent. Staff can search Bookings and Fleet, manage check-out and returns, and cancel reservations. Administrators can edit rates and listings, compare booking trends and recorded use, and open the records behind a metric.
- **Offline workspace** opens the local fleet and rental registers with fictional records. Changes reset when the application closes.
- **Offline workspace (local storage)** uses `RENTinMOTION.exe --persistent-sqlite-demo`. It saves records on this device in SQLite and works without the rental service. Both offline workspaces offer Analytics, contract value, rental starts, local return queues and filters for Rentals and Fleet.

For local connected use, apply D1 migrations, create fictional staff accounts and start the local Worker as described in the [web setup guide](../../web/README.md#local-development). Enter `http://127.0.0.1:8787` as the service address.

## Install and maintain

Prepare a trusted local feed with [New-RENTinMOTION-Release.ps1](../../tools/connected-windows/New-RENTinMOTION-Release.ps1). Pass the native executable with `-Application`, its compiled version with `-Version`, your absolute or workspace-relative output path with `-Feed`, and the Qt deployment directory with `-QtBin`. Publish subsequent versions to the same trusted local feed for ordinary updates. The builder writes the release manifest after the payload and installer are ready.

Run `Install-RENTinMOTION.cmd` from that feed. Setup installs for the current user under `%LOCALAPPDATA%\RENTinMOTION\Connected` by default. Open **RENTinMOTION Connected** from Start to choose a workspace, check for updates, install an available update or restore a previous version. Installations upgraded from 2.0.3 keep their original Start menu shortcut names. [Management script](../../tools/connected-windows/Manage-RENTinMOTION.ps1)

The manager verifies SHA-256 for the archive and every packaged file before activation. It stages a separate version directory and atomically replaces the active version pointer. It preserves the existing offline profile and blocks incompatible schema declarations. Rollback verifies the previous payload and selects it on the next launch. The feed is local and trusted. Its hashes detect damage and do not attest to a remote publisher.

## Build and verify

Use the Windows Qt 6.10.2 MinGW kit with Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG, plus CMake and Ninja. Add the Qt and matching compiler `bin` directories to `PATH`. Configure the `rental-studio-local` preset for your kit and build `rental_studio_qtquick_spike`. The default desktop version is `2.0.4`. Override it with `RIM_DESKTOP_VERSION` when building another local release.

- From `web/`, run `node scripts/test-native-connected.mjs <exe> [capture.png]` to verify the shared booking lifecycle, reporting drill-through, fleet editing and role boundaries on the installed desktop against disposable D1.
- Run `<exe> --offline-parity-smoke` to verify native analytics and rentals without a Worker. Set `RIM_OFFLINE_SMOKE_CAPTURE` to an absolute filename stem for the Overview and Analytics captures.
- Use [Test-RENTinMOTION-Update.ps1](../../tools/connected-windows/Test-RENTinMOTION-Update.ps1) with `-InitialFeed`, `-UpdateFeed` and a new `-OutputDirectory` to exercise both compiled releases in an isolated installation and fictional SQLite workspace. Keep the generated Qt payloads in an ignored local build folder.
