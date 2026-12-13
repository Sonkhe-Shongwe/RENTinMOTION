# E0 runtime baseline | executable diagnostic and physical evidence

> Current-method note (DEC-040, 2026-12-13): the original physical performance measurement protocol below is retained as historical design/diagnostic context. For E0-03 and E4-01 only, the owner-approved [revised method](E4_PHYSICAL_OWNER_RUNBOOK.md) uses existing quantitative diagnostics plus practical native usability review; see [decision register](DECISION_REGISTER.md). Original physical targets are aspirations, not certified or required instrumented gates. E4-02 and all other gates remain unchanged.


Checkpoint 77 adds two opt-in flags to the real Qt Quick app. Both run alone against the existing 131-vehicle temporary fictional portfolio, never persistent or arbitrary data. Normal launch is unchanged. The probe records first observed Qt swap after window sizing, then 30 trials each of native keyboard navigation/sidebar, controller-driven filtering/inspector, programmatic gallery scroll, valid quote, rejected booking and successful durable booking (return after each). It records exact state/command timing, Qt swap notifications and failures. Checkpoint 77 used queued notification delivery; checkpoint 78 timestamps direct signal emission. It saves raw JSON in an unused working directory. No invented samples or performance pass/fail threshold.

## Run on representative Windows hardware

Use existing Release build with the same Qt version; do not use QT_QUICK_BACKEND=software or synthetic QT_SCALE_FACTOR for physical measurements. Confirm the renderer, real display refresh, dimensions, scaling and hardware before comparison. From repo root (Python 3 standard library only):

```powershell
python tools/run_e0_baseline.py --exe build/ci/spikes/qtquick_p2/Release/rental_studio_qtquick_spike.exe --output build/e0-local-runtime --mode runtime
python tools/run_e0_baseline.py --exe build/ci/spikes/qtquick_p2/Release/rental_studio_qtquick_spike.exe --output build/e0-local-warm --mode startup --count 5 --condition warm
```

Use the real executable path if the existing local build directory differs. For five cold-start candidates, run one startup sample after each fresh boot before launching the app, in a distinct output directory with --condition fresh-boot-candidate. Document actual cache/boot conditions; the label alone does not certify cold cache. Collect hardware via Windows CIM (CPU, GPU, driver, RAM, OS; no machine/account names), and per-run Qt platform, renderer enum, viewport, screen, DPI and refresh. Keep raw results locally; share only reviewed fictional evidence. No automatic upload from the local script.

## Physical evidence still required

Qt's frameSwapped callback is not a DWM/display presentation timestamp. Checkpoint 77 queued delivery clustered notifications; checkpoint 78 uses direct timestamp capture with mutex-protected samples. Do not compare intervals across the two instrumentation versions as equivalent. The reported state-to-next-swap latency is not input-to-first-visible meaningful response. The startup value starts at main entry, not process creation; connection after window sizing can miss initial swaps. Diagnostic intervals can include idle gaps; do not compare them directly with the steady-animation outlier thresholds. Missing signals are null, not zero. Programmatic controller trials are not user input trials. Hosted Windows software-rendered probe is a harness execution check only.

Use suitable physical Windows display and already available presentation instrumentation (e.g. PresentMon/ETW if supported) to capture actual presented frame intervals, distinguish idle versus active movement, and record input-to-visible response with a defensible instrument. Run the same representative operations with >=30 measured repetitions, including actual scroll, filter, selection, navigation and booking success/failure; report p50/p95, outliers >25 ms and stalls >50 ms, separately report durable command timing and failures. Record >=5 cold and warm launches including process-to-visible startup timing. Preserve approved p95 <=100 ms and 60Hz/16.7ms targets and required 100/125/150% real scaling/viewport evidence; E4 repeats the protocol. No physical acceptance until actual samples satisfy the approved scope. Hosted runner cannot substitute for this hardware.

The automatic native workflow executes the accepted CTest inventory and one Windows runtime and startup diagnostic in separate steps, saving JSON as temporary artifacts. Historical checkpoint 77 evidence is retained in [its record](E0_VERIFICATION_77.json); the checkpoint 78 direct timestamp/cache revision subsequently passed ([evidence](E0_VERIFICATION_78.json)). Current inventory and run results are owned by the [latest evidence pointer](../../CONTINUATION_STATE.json).

Checkpoint 125 adds action-to-first-observed-Qt-swap timing in addition to the existing state-to-next-swap timing. The additive field preserves historical schema-1 compatibility; missing values remain null. Both diagnostics are signal observations, not proof of first meaningful presented feedback. The 125 and 126 hosted runs have been independently checked against their raw operation samples; see [125 evidence](E4_VERIFICATION_125.json) and [126 evidence](E4_VERIFICATION_126.json). Comparisons between different hosted processors are not controlled A/B measurements. Physical E0-03/E4 acceptance remains independent.

## Sequencing decision (DEC-027)

Owner explicitly approves outstanding E0-03 physical verification at E4 without weakening requirements or awarding unearned points. E0-03 remains open and E4 must preserve the baseline and comparison obligations. E1 may proceed; no physical performance result inferred from hosted diagnostics.
