# RENTinMOTION development | Native rental portfolio

This is the native RENTinMOTION development repository under the final approved portfolio name. [Start here](START_HERE.md) for the accepted baseline, active interface work and release status. [Continuation state](CONTINUATION_STATE.json) · [Live frontend workflow](docs/engineering/LDW_DIRECTIVE.md) · [Historical release recipe](docs/engineering/RELEASE_CANDIDATE_189.md). [Public RENTinMOTION portfolio](https://github.com/Sonkhe-Shongwe/VehicleRentalSystem) is the curated source-and-media release. [View the final Royal Graphite application, screenshots and demonstration](docs/showcase/README.md). Historical media below is not final product media.

RENTinMOTION is a Windows desktop app for managing vehicle rentals. Check fleet availability, prepare a quote, confirm a booking, and check the vehicle back in. The rental register keeps active contracts and return history in one place.

[Build from source](#build-from-source) · [Screenshots](docs/screenshots/README.md) · [Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md)

## Historical demo (original interface)

![Rental Studio walkthrough showing a quote, booking, return and restored vehicle availability](docs/media/rental-walkthrough.webp)

[Download the 67-second MP4](docs/media/rental-walkthrough.mp4?raw=true)

## Build from source

Rental Studio uses C++17 and Qt Quick.

1. Clone this repository and open the root `CMakeLists.txt` in Qt Creator.
2. Select a 64-bit Qt 6 desktop kit with Widgets, Quick, Quick Controls, Quick Dialogs, SQL, Test and SVG. The CI build uses Qt 6.8.3. For a Windows MinGW build, use a Qt kit built for MinGW.
3. Select the `rental-studio-local` CMake preset. Build and run the `rental_studio_qtquick_spike` target. `VehicleRentalSystem_A3` is the original Qt Widgets target.

## Try a rental

1. In **Vehicles**, search for `C001`, select the Toyota Corolla and choose **Book selected vehicle**.
2. Set the duration to three days and choose **Preview quote**. Enter **Demo Customer** and **0000000000**, then choose **Confirm booking**.
3. In **Rentals**, select the new contract and choose **Return selected rental**, then **Confirm return**. The contract appears in **History** and the Corolla is available again.

The baseline reset demo starts with sample records and resets when you close the app. The development application also offers an explicitly selected persistent fictional SQLite workspace via `--persistent-sqlite-demo`. The [architecture guide](docs/ARCHITECTURE.md#local-data) describes the separate modes, recovery and expanded operations. See [final portfolio release record](docs/engineering/RENTINMOTION_FINAL_RELEASE_243.md) for verified scope. The executable is retained locally.

[Asset credits](docs/ASSET_CREDITS.md)
