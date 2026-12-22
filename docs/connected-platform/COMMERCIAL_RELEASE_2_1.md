# RENTinMOTION | 2.1.0 release candidate

The commercial refinement introduces a graphical Windows installer, makes Local Workspace persistent by default, and refines product terminology and vehicle photography disclosures across Windows and web. Production remains on the [accepted web release](RELEASE.md) and the [public Windows 2.0.4 release](WINDOWS_RELEASE_2_0_4.md). The connected-platform and original desktop acceptance registers remain at 100/100. This candidate earns 0 additional points.

## Windows distribution

The x64 MSI uses WiX 5.0.2 and Windows Installer's standard maintenance and feature interfaces. Installation targets `C:\Program Files\RENTinMOTION` with administrator approval. Start includes Local Workspace and Connected Workspace. The optional desktop shortcut opens Local Workspace. Windows Installer registers the application in Installed Apps, manages repair and versioned updates, rejects older MSI versions, and removes its registered programs and shortcuts during uninstall. [Setup and maintenance](WINDOWS.md)

The installer has no custom action that moves, creates or removes user profiles. Each Local Workspace continues to use its existing per-user SQLite data, settings and media locations under Qt's application-data directory. The application handles older ledger schemas through the existing backup-first migration and workspace lock. Users who previously installed the 2.0.4 per-user package can keep or separately remove that program copy. Close one version before opening the same Local Workspace profile in the other.

WiX 5.0.2 and its UI extension introduce no additional project cost under the [versioned Microsoft Reciprocal License](../../tools/connected-windows/WIX-5.0.2-LICENSE.txt). The MSI retains the original runtime notices and points to the matching Qt and MinGW source published with 2.0.4. The MSI and application are unsigned. [2.0.4 runtime distribution and corresponding source](WINDOWS_DISTRIBUTION_NOTICES.md)

## Product presentation

Connected Workspace uses the existing shared service and role checks. Local Workspace opens by default and saves changes to its local ledger. Both present fleet, rental and reporting workflows. Public web access remains read-only with fictional records. Illustrative photography is disclosed in vehicle information and credits. Internal test entry points, compatible API paths and historical evidence remain available.

## Verification

The installer was built from application commit `fbf1238feb2f90d64b22a10dd016853231241dce` using Qt 6.10.2, MinGW 13.1 and WiX 5.0.2 on Windows 11 Pro x64 (build 26300). It is retained in the development workspace as `build/commercial-2.1.0-two-workspaces/RENTinMOTION-2.1.0-Windows-x64.msi`.

| Artifact | SHA-256 |
| --- | --- |
| Windows MSI | `cc030764e227d56793b2e76c55c5c53c3b716ca93daf3953b35de0c0b0318849` |
| Packaged Windows executable | `ad35a79d7372067ba8a370e00599ad56ddda703c2ae6dd1bbd89244ec8e3b32d` |
| Pinned 2.0.4 runtime input ZIP | `63525289af3138db9c86939759899909b807682a0e8a5c6d88b3fe78e3245bf3` |

Windows Installer's administrative extraction produced an executable with the same SHA-256 as the compiled application. Authenticode reported `NotSigned` for both binaries. The compiled MSI contains the welcome, licence, feature selection and maintenance dialogs, both branding images, and the two planned workspaces. The interactive wizard opened during development, but desktop automation blocked inspection of its screens. Graphical walkthrough remains a visual review item.

The elevated [Windows lifecycle test](../../tools/connected-windows/Test-RENTinMOTION-Msi.ps1) passed clean installation, Installed Apps registration, both shortcut configurations, repair of a removed file, uninstallation, upgrade from a 2.0.99 MSI fixture, downgrade rejection and final cleanup. The upgrade installed exactly the two intended Start shortcuts, carried the desktop shortcut choice forward and left the existing Local Workspace SQLite profile byte-for-byte intact. The 2.0.99 artifact is an internal MSI fixture for upgrade sequencing. The original 2.0.4 per-user installer remains covered by its [release evidence](WINDOWS_RELEASE_2_0_4.md).

The final executable opened Local Workspace directly when launched with no arguments. The accessibility tree showed the Fleet overview, Local Workspace and the fictional-record disclosure. The normal launch and close left the existing database unchanged.

Native verification covered all 153 registered checks in groups. The 18 targeted tests passed, including SQLite restart and migration, fleet and overview rendering, fixture isolation and booking cancellation. The Windows Widgets lifecycle passed at the machine's normal scale. The 125% and 150% geometry tests passed with Windows platform scaling suppressed for those processes so their explicit Qt factors were applied once. In the 132-check remainder, 130 passed on the first run. The compact archived-rental test passed on a separate Windows run. The keyboard-resize test passed with Qt's offscreen platform, while the Windows windowed run could report the closed Inspector outside the viewport. The preceding candidate reproduced that Windows result. The local logs are `build/commercial-two-workspace-*.log`.

The extracted executable passed the native Local Workspace analytics and scoped rental drill-down check with fictional fixtures. The Connected Workspace passed `web/scripts/test-native-connected.mjs`, including a browser reservation, native check-out and return, and a native rate change visible through the shared API. Local visual evidence is retained in `build/commercial-msi-verification` and is reproducible from the [Windows test commands](WINDOWS.md#build-and-verify).

| Locally retained rendered capture | SHA-256 |
| --- | --- |
| `workspace-review-overview.png` | `fef19675870b6de209f53e62e04d8e2dc8d6a8d0d3e2cab5cfba277ebfd422b3` |
| `workspace-review-analytics.png` | `647e1b7d38915ac18e85761e7affb02eaadb0911495edc100ed86014cf73c668` |
| `workspace-connected.png` | `b2c0d223f301a154b24bb40a04f6152fd4567476347cda6fe485f2e78769f35b` |

`npm run typecheck` and `npm test` passed, with all 11 web checks green. Browser review on the local Worker verified that customer and rental desk sign-in expose read-only access and that the vehicle image disclosure appears in the site footer.

## Approval

Review the 2.1.0 candidate before approving source promotion and deployment. Public Windows redistribution requires its separate owner approval, including the matching source and verified checksum.
