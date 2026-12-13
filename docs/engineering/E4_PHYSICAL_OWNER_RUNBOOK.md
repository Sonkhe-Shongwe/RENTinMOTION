# E4 | Remaining physical Windows verification

This is an operator checklist implementing the existing [runtime probe protocol](E0_RUNTIME_PROBE.md), [E0 contract](E0_FOUNDATION.md) and approved [design brief](../design/MASTER_DESIGN_BRIEF.md), not a new acceptance contract. [DEC-029](DECISION_REGISTER.md) was historical visual consistency approval; DEC-030 reopened E4-03. No physical test results are recorded here. **Do not execute against a superseded build.** First resolve [live state](../../CONTINUATION_STATE.json), reconcile current source verification and owner visual review; physical tests remain deferred until a current representative build is identified.

## Current route after LDW demonstration (checkpoint 176)

[Initial LDW demonstration](LDW_OWNER_ACCEPTANCE_176.md) is complete; [run 140](LDW_NATIVE_VERIFICATION_176.json) verifies application source `78616b5c4a75e42caf1cac6c9f04301144109036`. Use an exact-source normal embedded Release build, preferably with the existing owner-local Git/Qt 6.10.2 MinGW environment and dedicated RIM-LDW workspace. Do not use LIVE preview timings or require a new kit. Existing local executable is pinned to 49ed6963; confirm an exact-source representative build and actual environment before collecting physical evidence. The older kit and diagnostics below are historical comparison context; do not repeat the completed old-kit series. Original physical criteria in section 3 remain binding. Record toolchain differences from the prior MSVC baseline and do not attribute changes solely to code.

The [owner QA build record](E4_LOCAL_QA_BUILD_177.md) confirms the local normal Release candidate was built; use this binary for the next diagnostic, not the LIVE executable.

## Historical deferred physical verification and baseline (checkpoint 163)

DEC-038 prioritizes [LDW implementation](LDW_DIRECTIVE.md) before further owner-local retesting. Preserve the current verified kit and diagnostics. When the live state returns to physical verification, re-pin to the verified normal embedded build and use the existing requirements below. Preview-mode timings are not formal acceptance evidence.

Native run 130 passed for source `b72174b193f7f17cce9cfed739e50a03b9347f68`. [Verification](E4_VERIFICATION_163.json) includes sampled visual parity and inconclusive hosted performance comparison. The old checkpoint 160 kit is now superseded for current measurements. Its [owner diagnostic record](E4_OWNER_DIAGNOSTICS_163.json) is the historical physical-machine baseline; do not repeat that old diagnostic series. DEC-037 consumed successfully. The [verified checkpoint 166 kit](E4_QA_KIT_VERIFICATION_166.json) is available at [GitHub Actions](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49093089297/artifacts/16667841882) until 2026-12-16 09:42:31 UTC. Extract the entire ZIP into a new directory, separate from the old kit. Expected SOURCE_COMMIT.txt: `4e566158afbe7992135308861e97f406bb646925`; executable SHA-256: `6c8ecd0fc073010327b1213f802f31579cd5c501f822e6a72d4fb2527d783e0b`. Verify both before launch. Run one runtime diagnostic (no forced renderer or scale) to compare with the prior owner record. No repeat of the old-kit warm/fresh-boot diagnostic series. Alternatively use an exact-source Release local build. No repeat upload or retry grant.

```powershell
Get-Content .\SOURCE_COMMIT.txt
(Get-FileHash .\RentalStudioP2Review.exe -Algorithm SHA256).Hash
Remove-Item Env:QT_QUICK_BACKEND, Env:QT_SCALE_FACTOR -ErrorAction SilentlyContinue
$tag = Get-Date -Format "yyyyMMdd-HHmmss"
python .\run_e0_baseline.py --exe .\RentalStudioP2Review.exe --output ".\e4-inspector-163-$tag" --mode runtime
```

Return reviewed summary.json, run-1.json and run-1.log. Record display conditions. Stop on identity mismatch or failed diagnostic. Actual physical timing and accessibility requirements below are unchanged. First compare runtime diagnostics on the same hardware, then obtain actual presentation/input/startup and physical scaling/accessibility evidence per section 3. Do not substitute signals or infer acceptance; preserve original criteria.

## Historical verified physical-review candidate (checkpoint 157 application, superseded)

The owner accepted E1 under DEC-035/036. The historical diagnostic series used the existing [checkpoint 160 verified kit](E1_QA_KIT_VERIFICATION_160.json) for source `134f81a62e3fb83f601001f19168617a12d48972` (packaging source `bee59dbba5d2cd4a5007ac7b9c863f9d608bfa44`). Application source has since changed at checkpoint 163. The [download](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49040693509/artifacts/16645043303) expires 2026-12-15 23:42:12 UTC; an already extracted verified copy remains usable only for historical baseline comparison. No new packaging grant. No physical acceptance inferred.

### Historical first local diagnostic step (completed for this kit; do not repeat)

Close the running application. Open PowerShell in the extracted kit directory. Python 3 and existing compatible x64 Visual C++ runtime required. Verify source marker and executable before running. Use a fresh shell without forced software rendering or synthetic scale overrides. The following only reads the source marker/hash, removes overrides from this process, and runs the existing diagnostic harness in distinct local output directories:

```powershell
Get-Content .\SOURCE_COMMIT.txt
(Get-FileHash .\RentalStudioP2Review.exe -Algorithm SHA256).Hash
Remove-Item Env:QT_QUICK_BACKEND, Env:QT_SCALE_FACTOR -ErrorAction SilentlyContinue
$tag = Get-Date -Format "yyyyMMdd-HHmmss"
python .\run_e0_baseline.py --exe .\RentalStudioP2Review.exe --output ".\e4-runtime-$tag" --mode runtime
if ($LASTEXITCODE -ne 0) { throw "Runtime diagnostic failed" }
python .\run_e0_baseline.py --exe .\RentalStudioP2Review.exe --output ".\e4-warm-$tag" --mode startup --count 5 --condition warm
```

Expected source marker: `bee59dbba5d2cd4a5007ac7b9c863f9d608bfa44`; executable SHA-256 `07f1305c01312286b5bf4fa187a9dc2246922db5d8a90b173d5c28366135b50c`. Stop if either mismatches, or if commands fail. Return reviewed output JSON/logs from both folders (remove unrelated identifiers if present). Record actual Windows display resolution, scaling and refresh rate. These first diagnostic runs are not E0-03/E4-01 acceptance: actual process-to-visible cold/warm startup, presentation/input measurement and physical accessibility/scale evidence below remain required. No new paid tool or permanent environment change.

## Historical prebuilt development QA kit (checkpoint 136, superseded)

The instructions in this subsection describe the old build only; its binary is not a current physical acceptance candidate. Use a separately authorized verified current kit or exact-source local build when the active task calls for physical verification.

The one-time normal Windows CI run at checkpoint 136 stages the already relocated/tested executable as a temporary artifact named `rental-studio-e4-physical-qa-kit`, with three-day retention. This avoids installing Qt or compiling locally if the artifact is produced and a compatible x64 Microsoft Visual C++ runtime is already installed. It is not an installer, public release, signed package, or physical acceptance result. The source commit in the kit identifies the exact build; application source remains the checkpoint 133 version. Check the completed run, artifact digest and executable hash before use. Do not assume the artifact exists until CI confirms it. No recurring upload or manual dispatch authorized.

Extract the entire verified ZIP into a new folder. Run `Launch-Rental-Studio.cmd` for the temporary fictional demo. For the primary SQLite workflow, open PowerShell in the extracted folder and run:

```powershell
$exe = (Resolve-Path .\RentalStudioP2Review.exe).Path
$work = Join-Path $env:TEMP ("rental-e4-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null
Start-Process -FilePath $exe -ArgumentList "--persistent-sqlite-demo" -WorkingDirectory $work
```

For the existing diagnostic harness from the extracted folder (Python 3 required, distinct output directories):

```powershell
python .\run_e0_baseline.py --exe .\RentalStudioP2Review.exe --output .\e4-local-runtime --mode runtime
python .\run_e0_baseline.py --exe .\RentalStudioP2Review.exe --output .\e4-local-warm --mode startup --count 5 --condition warm
```

Use a shell without developer software-rendering or synthetic scaling overrides. The actual physical test requirements below remain unchanged. If the kit expires or prerequisites are unavailable, use the existing local build instructions. The artifact has now been downloaded and independently verified; see [checkpoint 136 kit evidence](E4_QA_KIT_VERIFICATION_136.json). The temporary [GitHub download](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/48999932996/artifacts/16628555775) expires 15 December 2026 at 19:02 SAST. No physical test completion claimed.

## 1. Obtain the exact application build

Use a representative physical Windows system (integrated GPU, approximately 8 GB RAM, suitable actual display) and a Release build pinned to the current application revision identified by the live state and verified native evidence after visual review. The earlier source `696957b6e6e05fc79b869334f03bd0b3e8f7d71f` (checkpoint 133) and 134–135 evidence are historical, not the current candidate. If using an existing checkout, first preserve any local work; do not reset or overwrite it. Use a separate checkout/build directory if necessary. Confirm Qt 6.8.3 and the native renderer. The existing [README](../../README.md) and [native workflow](../../.github/workflows/native.yml) specify the Qt kit and build configuration. No new purchase or paid tooling is required or authorized. If the existing hardware/tools are unsuitable, record that blocker rather than silently weakening targets.

From the repository root, check the source and ensure the existing Release executable is available. For an existing Qt 6.8.3 MSVC kit with Visual Studio 2022 and QT_ROOT_DIR configured, the CI-equivalent configure/build commands are:

```powershell
git rev-parse HEAD
cmake -S . -B build/ci -G "Visual Studio 17 2022" -A x64 "-DCMAKE_PREFIX_PATH=$env:QT_ROOT_DIR" -DBUILD_TESTING=ON -DBUILD_QTQUICK_P2_SPIKE=ON -DBUILD_P7_SQLITE_SANDBOX=ON -DBUILD_R2_INTER_FONT_TRIAL=ON
cmake --build build/ci --config Release --parallel 2
````

Use the actual local executable path if different. Do not proceed with a failed build. For physical measurements, use a shell without QT_QUICK_BACKEND=software or synthetic QT_SCALE_FACTOR overrides; do not change permanent system settings via scripts.

## 2. Run existing safe diagnostics

```powershell
python tools/run_e0_baseline.py --exe build/ci/spikes/qtquick_p2/Release/rental_studio_qtquick_spike.exe --output build/e4-local-runtime --mode runtime
python tools/run_e0_baseline.py --exe build/ci/spikes/qtquick_p2/Release/rental_studio_qtquick_spike.exe --output build/e4-local-warm --mode startup --count 5 --condition warm
````

The runner uses separate disposable fictional workspaces and refuses an existing output directory. For five fresh-boot candidates, run one startup sample per actual fresh boot with --count 1 --condition fresh-boot-candidate and distinct output directory names. Record actual boot/cache conditions. Qt swap and controller-state observations are diagnostic only, not actual displayed-frame/input-to-visible measurements. Preserve raw JSON and logs. Never use a real customer workspace.

## 3. Collect physical evidence against the approved criteria

| Check | Evidence to return |
|---|---|
| E0-03 | Exact machine CPU/GPU/driver/RAM/OS, Qt version, renderer, build, fixture, logical and physical work area, DPI/refresh, measurement tool; at least five cold and warm launch samples, baseline and limitations. |
| E4-01 | Repeat comparable baseline operations on representative hardware. At least 30 actual input repetitions per representative operation after warm-up (scroll, navigation, filter, inspector, sidebar, booking success/failure); input-to-first meaningful visible response p50/p95 and failures, target p95 <=100 ms. Separate durable command completion. Actual presented-frame samples during steady movement, p95 <=16.7 ms at 60 Hz (approved 0.5 ms timing tolerance where applicable), <=1% intervals >25 ms, report stalls >50 ms. Use available presentation instrumentation (e.g. PresentMon/ETW if supported) and a defensible input-to-visible instrument; record method limitations. No Qt-swap substitution. |
| E4-02 | At actual Windows 100/125/150% scaling, record available work area, physical/logical window dimensions including 1500x860, 1280x720, 1024x660 as required; exercise expanded/collapsed rail, resize, long content and reachable controls. Check real rendered foreground/background contrast (normal >=4.5:1, large >=3:1, active nontext/focus >=3:1), disabled separately. Verify keyboard journeys, visible focus, modal containment/return, Escape and actual Windows screen reader, ordinary/reduced-motion preference and the required empty/no result/loading/unavailable/failure/disabled/selected/focused/pressed/success states. No synthetic scaling substitution. |

Use only fictional records, preferably a disposable separate working directory for interactive primary SQLite launch. The app's existing explicit --persistent-sqlite-demo mode writes its own local fictional workspace; do not launch against a real-data directory. Keep all raw results locally and review before sharing; exclude machine/account names or unrelated data. If a size, instrument, screen-reader path or trial cannot be verified, record exactly what is missing. A normal CI pass or a user statement alone does not certify physical measurements.

## 4. Return evidence

Return the raw diagnostic output directories, actual presentation/input/startup samples and measurement method, and a short per-scaling/state/keyboard/screen-reader results record with screenshots where useful. State tested source, date, actual environment, pass/fail/blocked per criterion, failures and limitations. Compare like-for-like baseline and final samples; report any missing historical physical baseline explicitly. [Checkpoint 133 evidence](E4_VERIFICATION_133.json) is historical hosted-only evidence. Resolve the latest application evidence from [live state](../../CONTINUATION_STATE.json). E0-03/E4-01/E4-02 remain unearned until the original criteria are satisfied; E4-04 final integrated owner approval and release are separate. No automatic upload.
