# RENTinMOTION 2.1.0 | Release verification

The owner approved retaining [administrator-assisted password recovery](ACCOUNT_MANAGEMENT.md#administrator-lockout-and-recovery-for-210), private test-only MSI packaging, and a clean-machine installation rehearsal. Public deployment, main promotion and installer redistribution require separate approval.

The private report is generated under `build/release-closure`. Its HTML groups the rendered browser and Windows screens by workflow and viewport. Its JSON records dimensions, SHA-256 for each capture, engineering outcomes and evidence links. The portable visual archive contains only the gallery, screenshots and selected evidence. Installer binaries, D1 data, credentials, browser traces and test logs stay out of that archive.

## Verification coverage

- The browser visual pass verifies navigation, page-width overflow, document landmarks, keyboard entry to the skip link, loaded photos and the rendered time-series chart. The suite also checks account action alignment and customer and staff workflows.
- The native verification uses actual Windows keyboard input and UI Automation, Qt input and focus checks, responsive workspace captures, and a shared browser-to-Windows reservation and return. The protected Connected sign-in field exposes a label relation on the Qt 6.10 Windows kit and retains its accessible name fallback on older kits.
- Cloudflare D1 Time Travel restored the earlier reservation and its rate after a later cancellation. The isolated database passed integrity checks and was removed. The rehearsal used synthetic data and no Worker deployment. [Cloudflare D1 Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/)
- The hosted MSI rehearsal builds and uses a private package on a standard disposable Windows VM. It verifies machine-wide registration, Program Files, the two Start menu shortcuts, the optional desktop shortcut, repair, upgrade from the versioned 2.0.99 MSI fixture, downgrade refusal, uninstall and SQLite profile preservation. The local candidate MSI also has administrative extraction and executable-hash evidence. The quiet rehearsal leaves welcome wizard presentation and Windows trust prompts for separate visual review.

The visual report covers hierarchy, legibility, density and consistency. The test evidence covers the exercised accessibility and interaction paths. Formal screen-reader conformance and every possible input sequence are outside this verification.

## Verified candidate

The tested source is `6df1a9b037347d94eb0bb929d0534da1c6b1c9e0`. The consolidated gallery contains 100 screenshots across customer web, the web Rental Desk, Windows Connected and Windows Local. The final Connected capture was refreshed after the password label changed. The unchanged Local screens reuse the rendered SQLite workflow evidence.

| Check | Outcome |
| --- | --- |
| Windows input and accessibility | Qt input, cross-client booking and Windows UI Automation passed. The latter also passed against the exact extracted private MSI payload. |
| Hosted recovery | Restored the earlier reservation in a new disposable Cloudflare D1 database and verified its removal. |
| Private MSI | Clean Windows VM lifecycle and SQLite profile preservation passed. Runner MSI SHA-256 `38208c7d99be706ea667c4c4f20ff525800277579d5576bec9fbc0484820cf76`. Local MSI SHA-256 `96a29a796c24bc136da85f2742946aac4587a8df70a3dc98fcaff93ceb751f84`. Both packages are unsigned and stayed within their test environments. [Installer rehearsal](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52414214890) |
| Remote CI | Web verification, native Windows and Linux CTests, and the Windows-to-browser lifecycle passed. [Connected CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52414214733) · [Native CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52414214747) |

The gallery is in `build/release-closure/index.html`. The portable visual archive is `build/RENTinMOTION-2.1.0-visual-review-6df1a9b.zip`. This engineering verification awarded zero additional acceptance points.

## Owner visual approval and installer preview

The owner approved the 2.1.0 application visual review for both web experiences and both Windows workspaces. The installer review and final release authorisation remain pending.

The verified local MSI opened the graphical **RENTinMOTION Setup** wizard in full UI mode on the owner’s Windows machine. The private log at `build/release-closure/installer-review/wizard.log` recorded `WelcomeDlg` before the installation sequence. Windows reported `NotSigned` for the MSI. A byte-identical private copy was marked as Internet-origin for a publisher warning check. No publisher warning was observed during the preview. The preview stopped before installation and elevation. [Windows Installer and UAC](https://learn.microsoft.com/en-us/windows/win32/msi/using-windows-installer-with-uac)
