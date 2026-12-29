# RENTinMOTION 2.1.0 | Release verification

The owner approved retaining [administrator-assisted password recovery](ACCOUNT_MANAGEMENT.md#administrator-lockout-and-recovery-for-210), private test-only MSI packaging, and a clean-machine installation rehearsal. Public deployment, main promotion and installer redistribution require separate approval.

The private report is generated under `build/release-closure`. Its HTML groups the rendered browser and Windows screens by workflow and viewport. Its JSON records dimensions, SHA-256 for each capture, engineering outcomes and evidence links. The portable visual archive contains only the gallery, screenshots and selected evidence. Installer binaries, D1 data, credentials, browser traces and test logs stay out of that archive.

## Verification coverage

- The browser visual pass verifies navigation, page-width overflow, document landmarks, keyboard entry to the skip link, loaded photos and the rendered time-series chart. The suite also checks account action alignment and customer and staff workflows.
- The native verification uses actual Windows keyboard input and UI Automation, Qt input and focus checks, responsive workspace captures, and a shared browser-to-Windows reservation and return. The protected Connected sign-in field exposes a label relation on the Qt 6.10 Windows kit and retains its accessible name fallback on older kits.
- Cloudflare D1 Time Travel restored the earlier reservation and its rate after a later cancellation. The isolated database passed integrity checks and was removed. The rehearsal used synthetic data and no Worker deployment. [Cloudflare D1 Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/)
- The hosted MSI rehearsal builds and uses a private package on a standard disposable Windows VM. It verifies machine-wide registration, Program Files, the two Start menu shortcuts, the optional desktop shortcut, repair, upgrade from the versioned 2.0.99 MSI fixture, downgrade refusal, uninstall and SQLite profile preservation. The local candidate MSI also has administrative extraction and executable-hash evidence. The quiet rehearsal leaves welcome wizard presentation and Windows trust prompts for separate visual review.

Use the report for aesthetic approval of hierarchy, legibility, density and consistency. The test evidence covers the exercised accessibility and interaction paths. Formal screen-reader conformance and every possible input sequence are outside this verification.
