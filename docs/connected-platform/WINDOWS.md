# RENTinMOTION | Windows setup and operation

RENTinMOTION for Windows offers Connected Workspace and Local Workspace. Included rental records are for illustration. Local Workspace keeps records and settings on the current device.

## Windows 2.1.1

Download the [Windows x64 MSI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/RENTinMOTION-2.1.1-Windows-x64.msi) and [SHA-256 checksums](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/SHA256SUMS.txt), then open the verified MSI and follow the setup wizard. The installer registers the program for all users and Windows may ask for administrator approval. The default program folder is `C:\Program Files\RENTinMOTION`. The features page lets you add an optional desktop shortcut.

In Start, open **RENTinMOTION** for Connected Workspace or **RENTinMOTION - Local Workspace** for the local ledger. The optional desktop shortcut opens Connected Workspace. Each Windows user has a separate local profile. Windows Installer maintains the program files.

- **Update** by opening the MSI for a newer release. Windows Installer replaces the program files and keeps the selected shortcuts.
- **Repair** by reopening the MSI for the installed version and selecting **Repair**. Keep the original installer available as a repair source.
- **Uninstall** from **Settings → Apps → Installed apps → RENTinMOTION**. Windows removes the installed program and shortcuts. User records, uploaded images, preferences and backups remain available for a future installation.

Windows 2.1 opens the existing 2.0.4 local SQLite profile directly under the current user's application-data folder. Existing preferences and images travel with that profile. If the profile needs an older schema upgraded, the application runs its existing backup-first migration under a workspace lock. Earlier per-user program copies can coexist with the MSI. Close the old Local Workspace before opening the new one.

Verify the MSI SHA-256 supplied with the release before opening it. The installer and application are unsigned. Windows can show a publisher warning depending on its security policy and how the file was obtained. The [commercial refinement record](COMMERCIAL_RELEASE_2_1.md) tracks verification and publication. [Windows Installer and User Account Control](https://learn.microsoft.com/en-us/windows/win32/msi/using-windows-installer-with-uac)

## Previous Windows 2.0.4 download

1. Download the [Windows 2.0.4 installer ZIP](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip) and [SHA-256 checksums](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/SHA256SUMS.txt).
2. From the download folder, run `Get-FileHash .\RENTinMOTION-2.0.4-Windows-x64.zip -Algorithm SHA256` in PowerShell and compare it with the installer entry in `SHA256SUMS.txt`.
3. Extract the outer ZIP and run `Install-RENTinMOTION.cmd`. Keep the setup scripts, `channel.json` and inner ZIP in the same local folder. Open **RENTinMOTION Connected** from Start.

The [2.0.4 release notes](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4) cover its unsigned scripts, Windows security guidance and source companion. [2.0.4 distribution notices](WINDOWS_DISTRIBUTION_NOTICES.md)

## Choose a workspace

- **Connected Workspace** opens the configured rental service automatically. Sign in with your email and password. For a different authorized service, use **Sign-in options → Service address**. Staff can search Bookings and Fleet, manage handovers and returns, and cancel reservations. Administrators can edit rates and listings, compare rental performance and manage users. **My account** manages personal sign-in details and display name.
- **Local Workspace** opens from its separate Start entry. It saves records in SQLite and independently offers reservations, rentals, operational reports, fleet management and analytics from its own records.

For owner review, open the preconfigured shortcuts and follow the [acceptance workbook](OWNER_ACCEPTANCE.md). Developers running a separate loopback service can use **Sign-in options**. [Development setup](../../web/README.md#local-development)

<a id="install-and-maintain"></a>

## Historical 2.0.x installer workflow

Prepare a trusted local feed with [New-RENTinMOTION-Release.ps1](../../tools/connected-windows/New-RENTinMOTION-Release.ps1). Pass the native executable with `-Application`, its compiled version with `-Version`, your absolute or workspace-relative output path with `-Feed`, and the Qt deployment directory with `-QtBin`. Publish subsequent versions to the same trusted local feed for ordinary updates. The builder writes the release manifest after the payload and installer are ready.

Run `Install-RENTinMOTION.cmd` from that feed. Setup installs for the current user under `%LOCALAPPDATA%\RENTinMOTION\Connected` by default. Open **RENTinMOTION Connected** from Start to choose a workspace, check for updates, install an available update or restore a previous version. Installations upgraded from 2.0.3 keep their original Start menu shortcut names. [Management script](../../tools/connected-windows/Manage-RENTinMOTION.ps1)

The manager verifies SHA-256 for the archive and every packaged file before activation. It stages a separate version directory and atomically replaces the active version pointer. It preserves the existing offline profile and blocks incompatible schema declarations. Rollback verifies the previous payload and selects it on the next launch. The feed is local and trusted. Its hashes detect damage and do not attest to a remote publisher.

## Build and verify

Use the Windows Qt 6.10.2 MinGW kit with Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG, plus CMake and Ninja. Add the Qt and matching compiler `bin` directories to `PATH`. To reproduce the released application version, check out `v2.1.1`, configure the `rental-studio-local` preset with `-DRIM_DESKTOP_VERSION=2.1.1` and build the Qt Quick desktop target.

Use WiX 5.0.2 and the matching UI extension to run [New-RENTinMOTION-Msi.ps1](../../tools/connected-windows/New-RENTinMOTION-Msi.ps1). Supply the built executable, its version and source commit, the verified public 2.0.4 ZIP as the runtime source, the WiX and MinGW objdump paths, and a fresh output directory. The builder emits the MSI and its SHA-256. The legacy `--persistent-sqlite-demo` argument remains compatible with 2.0.4 shortcuts. The standard arguments are `--local` and `--connected`.

- From `web/`, run `node scripts/test-native-connected.mjs <exe> [capture.png]` to verify the shared booking lifecycle, reporting drill-through, fleet editing and role boundaries on the installed desktop against disposable D1.
- Run `<exe> --offline-parity-smoke` to verify native analytics and rentals without a Worker. Set `RIM_OFFLINE_SMOKE_CAPTURE` to an absolute filename stem for the Overview and Analytics captures.
- For the MSI, use [Test-RENTinMOTION-Msi.ps1](../../tools/connected-windows/Test-RENTinMOTION-Msi.ps1) on an elevated, clean Windows test machine with the candidate, a 2.0.99 test MSI built from the same WiX source and a disposable copy of a populated Local Workspace profile. The fixture exists to check Windows Installer's major-upgrade sequence. Keep generated payloads in an ignored local build folder.
- The historical 2.0.x feeds have a separate [update test](../../tools/connected-windows/Test-RENTinMOTION-Update.ps1).
