# Native Overview experiment

This is the local review record for `codex/overview-experiment`, based on integrated Grand Tour `6ce8c49b4c2d98abcd58c8c38f45887b9923f9d8`. The owner requested an independent Overview experiment for review. That request covers the experimental composition and shared navigation presentation. The approved Grand Tour source and release routing remain on main. This experiment has no weighted acceptance change. The existing register records 97 of 100 overall, 10 of 10 in E4, and 0 of 3 in the deferred release phase.

## Live baseline review

The running Grand Tour preview repeated the availability percentage in the metric strip, ring and progress bar. The photo sat in a large matte with its caption over the top of the image. A stack of panels and repeated summaries consumed the first viewport, cutting into recent contracts and the second available vehicle at the local desktop size.

## Three layouts explored

```text
OPERATIONS REGISTER              PHOTOGRAPHY-LED FLEET           DISPATCH SPREAD
nav / overview                   rail | overview                 nav / overview
┌──────────────┬─────────┐       ┌──────────────────────┐        ┌───────────┬──────────┐
│ KPI strip    │ Return  │       │ Large vehicle image  │        │ Reference │ Fleet    │
│              │ + photo │       ├──────────┬───────────┤        │ photo and │ status   │
│ Contract     ├─────────┤       │ Return   │ KPI strip │        │ return    │ + meter  │
│ register     │ Ready   │       ├──────────┼─────┬─────┤        ├───────────┼──────────┤
│              │ queue   │       │ Recent   │ Car │ Car │        │ Contracts │ Vehicles │
└──────────────┴─────────┘       └──────────┴─────┴─────┘        └───────────┴──────────┘
```

The operations register served a larger queue well, but left the two real contracts and one exception in competing regions. The photography-led layout gave model references centre stage and pushed the actionable return down. The selected dispatch spread gives the return and its photo a shared graphite frame. The fleet snapshot and readiness meter sit beside it on the paper surface. The recent contracts and available vehicles continue down those same column edges.

Navigation and interaction references included [Linear](https://linear.app/) and [Raycast](https://www.raycast.com/). Typographic hierarchy and register density drew on [Geist](https://vercel.com/geist/introduction), [Attio](https://attio.com/) and [Mercury](https://mercury.com/). Automotive composition drew on [Porsche Design System](https://designsystem.porsche.com/) and [Awwwards](https://www.awwwards.com/). [Refero](https://refero.design/) was consulted as an index.

## Native refinements

1. The first LDW render replaced the card grid with a split composition. The photo crop cut through the Ranger's wheels and the two adjacent actions competed with the vehicle and due date.
2. The second render gave the photograph a taller frame, moved Search fleet beside the status figures, tightened the shell brand and collapse control into one row, and increased figure size. A disposable return changed the feature to the first available Toyota Corolla and refreshed the status figures, contract rows and available list.
3. The next pass reduced the width of the return button to give the vehicle and date more space and extended the split down to the normal minimum desktop viewport.
4. The wide native capture showed the availability count clipped below the vehicle rows. The final pass reclaimed vertical space around the heading, increased the wide photo's visible height, centred the wide navigation, and verified the count and both vehicle rows fit in the first viewport.

All records, counts, booking values, navigation targets and model-matched images come from the existing native controllers and assets. The readiness meter shows the existing available-to-total share. Wide windows use the horizontal navigation and compact windows use the collapsible vertical navigation.

## Local reproduction

The ordinary embedded executable starts a disposable fictional session when run without options. Use the local Qt 6.10.2 MinGW 64-bit runtime, GCC 13.1, CMake 3.30.5 and Ninja 1.12.1. The CMake configuration uses `BUILD_TESTING=ON`, `BUILD_QTQUICK_P2_SPIKE=ON`, `BUILD_P7_SQLITE_SANDBOX=ON` and the offline default `BUILD_R2_INTER_FONT_TRIAL=OFF`. The experiment used a locally preserved Grand Tour LDW backend for visual iteration, then rebuilt the embedded QML for regression and review.

Build with `cmake --build <local-build-dir> --parallel 4`. Run `ctest --test-dir <local-build-dir> --output-on-failure` with the local Qt and MinGW binaries on PATH, `QT_QPA_PLATFORM=windows` and `QT_QUICK_BACKEND=software`. The final embedded executable SHA-256 is `38e42b0bd1245fa65edaa18bac37dfa85081bab99c5f4ff2c0b00d1c82125e1b`.

## Rendered evidence

The two catalogue captures use the bundled 131-vehicle fictional fixture. The minimum-width capture uses the smaller fixture from the Overview smoke test. The baseline image is the original Grand Tour window captured in its local LDW session.

| Capture | SHA-256 |
| --- | --- |
| [Grand Tour baseline](evidence/overview-experiment/grand-tour-baseline.jpeg) | `97f48234487ac2c161fa2f0e00e59e46c7706e1373b50c9d24d9dcedb52f5cec` |
| [1500 × 860](evidence/overview-experiment/overview-1500x860.png) | `c203285fa0ec85e140eba9cb6bde955ab6486132e2ce25b74ada63764269cdb4` |
| [1280 × 720](evidence/overview-experiment/overview-1280x720.png) | `d3f73cdea013d24f2b263c8a42f5a4a1ad59908d3347ea21fbdea75c69c8f1bf` |
| [1024 × 660](evidence/overview-experiment/overview-1024x660.png) | `a9028696ff2847e8177f2dcb2eef7a47ee282971f57593e8586cf40aed107f69` |

## Verification results

- Manual LDW interaction opened the oldest overdue rental, returned fictional contract R001 and observed the available count change from 130 to 131. A separate preview opened Toyota Corolla C001 in the Fleet gallery from its Overview row. The final embedded build also opened to Overview through the local launcher.
- The first full configured run passed 144 of 153 tests. The final 25-test batch covered the updated scroll-range and hover-contrast assertions, the real C++ Overview snapshots and route targets, the booking commands, and the wide and compact shell. That batch passed 22 checks. Both Fleet Gallery accessibility assertions failed identically on the unchanged Grand Tour executable under the same local Qt runtime. The wide Fleet Escape check failed in the batch and passed three consecutive isolated CTest runs on the final executable. The initial compact booking-cancel failure passed the final batch and a separate direct run.
- Screenshot hashes above come from the final built executable. The package, release, and formal owner acceptance records retain their Grand Tour status. The two optional Inter trial cases are outside this offline configuration.
