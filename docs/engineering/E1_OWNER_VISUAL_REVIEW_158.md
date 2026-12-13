# E1 | Historical native owner review (checkpoint 158)

**Historical handoff.** The E1 review concluded at checkpoints 161–162. Source 157 and kit 160 are superseded for current QA by source 163 and kit 166. Follow [live state](../../CONTINUATION_STATE.json) and [LDW](LDW_DIRECTIVE.md) for current iteration. The pinned instructions below preserve historical evidence, not a current download recommendation.

Verified application source: `134f81a62e3fb83f601001f19168617a12d48972` (checkpoint 157), [run 124](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49034934532), [native evidence](E1_REFINEMENT_VERIFICATION_157.json). The [owner's redesign brief](E1_OWNER_REFINEMENT_152.md) governs this review. Prior checkpoint 151 ZIP is superseded, not a current review candidate.

## Review the real hosted captures

- [Windows screenshots](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49034934532/artifacts/16642473036) and [Linux screenshots](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49034934532/artifacts/16642723490): 65 PNGs each, verified digests and CRC; expiry 2027-03-12T22:32:54Z.
- Start with catalogue-qt-overview-1500x860.png, catalogue-qt-fleet-all-1500x860.png and catalogue-qt-rentals-1500x860.png; compare 1280x720 variants and e4-primary-* equivalents. The unavailable/multiple-overdue screenshots establish exceptional-state rendering, not owner acceptance.

## Obtain the exact native build

If Qt 6.8.3 MSVC x64/Visual Studio 2022 is already installed, build from a fresh checkout. In a configured PowerShell session with QT_ROOT_DIR and runtime dependencies available:

```powershell
git clone https://github.com/Sonkhe-Shongwe/RentalStudio-Development.git RentalStudio-review-157
cd RentalStudio-review-157
git checkout --detach 134f81a62e3fb83f601001f19168617a12d48972
git rev-parse HEAD
cmake -S . -B build/ci -G "Visual Studio 17 2022" -A x64 "-DCMAKE_PREFIX_PATH=$env:QT_ROOT_DIR" -DBUILD_TESTING=ON -DBUILD_QTQUICK_P2_SPIKE=ON -DBUILD_P7_SQLITE_SANDBOX=ON -DBUILD_R2_INTER_FONT_TRIAL=ON
cmake --build build/ci --config Release --parallel 2
$exe = (Resolve-Path .\build\ci\spikes\qtquick_p2\Release\rental_studio_qtquick_spike.exe).Path
$work = Join-Path $env:TEMP ("rental-review-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null
Start-Process -FilePath $exe -WorkingDirectory $work
# Close temporary mode before launching primary fictional SQLite mode.
Start-Process -FilePath $exe -ArgumentList "--persistent-sqlite-demo" -WorkingDirectory $work
```

Stop if a command fails; use the same Qt Creator kit/target if dependencies are not on PATH. These are source-pinned instructions, not a locally executed build. Use fictional data only. If local tools are unavailable, request separate explicit permission for one new temporary QA kit through ordinary automatic CI with R0, short retention, source identity and relocated-functional verification. DEC-032 was consumed; no new authorization, recurring upload, manual dispatch or release is implied.

## Owner review

Review Overview KPI order, left photo, readiness and density; Vehicles catalogue dominance, search, gallery/table and selected inspector; Rentals separation, details, booking and return; primary mode operations/reservations/reports and persistence. Follow the functional checklist in [historical review instructions](E1_OWNER_VISUAL_REVIEW_148.md#review-checklist), but use only the new source above. Check expanded/collapsed navigation, resizing and keyboard reachability. Report what is accepted or needs correction for E1-01..05. E4-03 approval, physical E0-03/E4-01/E4-02, E4-04, brand and release are separate. No points awarded merely because CI or hosted review passed.

## Checkpoint 159: authorized temporary QA kit

[DEC-034](DECISION_REGISTER.md) authorizes one new automatic Windows kit for the exact reviewed application above, three-day retention. Its availability and verified digest are not established by authorization. Follow [live state](../../CONTINUATION_STATE.json) for the result. Once independently verified, extract the full ZIP and run `Launch-Rental-Studio.cmd` or `Check-Rental-Studio.cmd`. Compatible x64 Visual C++ runtime required. For primary fictional SQLite, open PowerShell in the extracted folder:

```powershell
$exe = (Resolve-Path .\RentalStudioP2Review.exe).Path
$work = Join-Path $env:TEMP ("rental-review-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null
Start-Process -FilePath $exe -ArgumentList "--persistent-sqlite-demo" -WorkingDirectory $work
```

No new retry, recurring package or manual dispatch. Review both modes; final acceptance remains separate.

## Checkpoint 160: verified download

[Windows QA ZIP](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49040693509/artifacts/16645043303) expires 2026-12-15 23:42:12 UTC (2026-12-16 01:42:12 SAST). [Independent verification](E1_QA_KIT_VERIFICATION_160.json). Archive SHA-256 `2f4a4bd5bf4778f43d945c5d2db4624caf78484b30d2fb8f34d1bcd2bc7beea9`; executable SHA-256 `07f1305c01312286b5bf4fa187a9dc2246922db5d8a90b173d5c28366135b50c`. Extract all files to a fresh folder. Launch temporary demo using Launch-Rental-Studio.cmd; use the primary mode instructions above in a separate disposable working directory. Do not reuse the superseded 151 kit. DEC-034 consumed successfully; no further upload or retry authorized. No owner or physical acceptance implied.

## Checkpoints 161–162: E1 acceptance

DEC-035 approves Overview; DEC-036 approves all remaining E1 areas. Source 157 accepted for E1 only, 18/18. Individual owner hands-on actions not independently witnessed beyond Overview screenshot. Continue with [physical verification](E4_PHYSICAL_OWNER_RUNBOOK.md); separate E4 and release approvals remain outstanding.
