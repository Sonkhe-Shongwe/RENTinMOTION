# RENTinMOTION | Engineering verification

## Release verification

The 2.1.1 release evidence covers live two-way profile synchronisation, a Windows upgrade from 2.1.0 and preservation of the Local Workspace profile. The earlier MSI rehearsal covered clean installation, upgrades, repair and removal. [Release evidence](connected-platform/RELEASE.md) · [Web CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52494573080) · [Native CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52494572912)

Use `python docs/engineering/validate_documentation.py --ref HEAD` from a complete Git checkout to verify links and release records against the committed source. The [QA register](qa/ACCEPTANCE_REGISTER.md) describes the acceptance criteria and baseline evidence.

## Run locally

The web suite runs from `web/` with Node.js 24. It uses isolated D1 storage and Playwright browser sessions. Follow the [web prerequisites](../web/README.md#local-development) and the [automated acceptance guide](connected-platform/AUTOMATED_ACCEPTANCE.md).

```sh
npm test
npm run acceptance -- --web-only
```

Configure the `rental-studio-local` preset with a Qt 6 desktop kit. From a terminal configured for that kit:

```sh
cmake --preset rental-studio-local
cmake --build --preset rental-studio-local-all --config Debug
ctest --preset rental-studio-local-all -C Debug
```

CTest covers stale quotes, booking conflicts, failed writes, SQLite persistence and recovery, pricing and reports. Qt tests exercise keyboard navigation and native booking, checkout, return, CSV export and profile restart workflows.

For focused primary-workspace regression after building:

```sh
ctest --preset rental-studio-local-all -C Debug -R "rental_studio_e2_primary_(native_restart|commands)"
```

For hosted or owner-local performance diagnostics, follow the [runtime probe protocol](engineering/E0_RUNTIME_PROBE.md). Hosted software rendering and marker-constrained test workspaces do not certify physical display performance, ordinary app-local installation or final owner acceptance.

## Screenshots

The [GitHub Actions workflow](../.github/workflows/native.yml) runs on Linux GCC and Windows MSVC with Qt 6.8.3. The catalogue and SQLite Lab tests capture the running Qt application at 1500 × 860 and 1280 × 720. To reproduce those two groups after building:

```sh
ctest --preset rental-studio-local-all -C Debug -R "portfolio_catalog|p7_actual_app_lab"
```

Use a Windows display area large enough for the wide capture. CI checks the PNG dimensions, integrity and basic pixel variation before uploading screenshots for visual review.

## Walkthrough

The [walkthrough](media/rental-walkthrough.mp4?raw=true) uses frames captured on Windows from [`536aede8e976`](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem/commit/536aede8e9767ecb8679079d333beaf776b7c8d7) in [run 43415843061](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem/actions/runs/43415843061). The 67-second edit adds captions and pauses.

In a fresh working directory, run the built Qt Quick app with `--portfolio-demo-capture` as its sole argument. It uses a temporary session and writes 54 frames to `portfolio-demo-frames`. The Windows job checks the booking and return and uploads the frames.

## Historical upstream CI

Source [`536aede8e976`](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem/commit/536aede8e9767ecb8679079d333beaf776b7c8d7) passed 150 CTests on Ubuntu GCC and 150 on Windows MSVC with Qt 6.8.3. Both jobs checked eight screenshots, and Windows passed eight relocated-app checks. That run left clean-machine offline testing pending. Later results are linked from the [native baseline record](../CONTINUATION_STATE.json). [Upstream CI run](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem/actions/runs/43415843061)
