# E1 integrated owner review | checkpoint 148 (historical)

**Historical handoff, not a current executable recommendation.** The verified checkpoint 151 kit and its source were superseded by owner-directed refinement in [checkpoint 152](E1_OWNER_REFINEMENT_152.md). Resolve [live state](../../CONTINUATION_STATE.json) before building or reviewing. The functional checklist remains useful; re-pin all commands to a verified current application source. No new kit grant is implied.

Application source: `a1d0a91275a36d1bb5a6d1aea4d0e5e79b770fc1` (checkpoint 147). [Native run](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49017493571) · [verified evidence](E1_RECONSTRUCTION_VERIFICATION_147.json) · [live state](../../CONTINUATION_STATE.json). This handoff requests actual native appearance/interaction feedback; it is not a release, final brand approval or physical acceptance.

## Review actual evidence

- [Windows native captures](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49017493571/artifacts/16635587966) and [Linux native captures](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49017493571/artifacts/16635776433): 65 PNGs each, independently verified archive digests and CRC.
- [Windows temporary lifecycle frames](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49017493571/artifacts/16636045779): 54 frames, nine representative states reviewed. Artifacts expire 2027-03-12T19:39:57Z. Exact source reproduces the captures via ordinary CI. See evidence record for limitations and SHA-256.
- The earlier checkpoint 136 Windows QA kit predates reconstruction and must not be treated as this build. No new executable kit is present in run 114. Existing kit authorization was one-time and consumed. A new temporary kit requires explicit owner authorization; no manual dispatch or recurring upload implied.

## Run the current native application

Use the existing Qt 6.8.3 MSVC x64 / Visual Studio 2022 kit and CMake. Preserve any existing local changes by cloning into a fresh directory (commands assume this destination does not already exist). If the required tools are unavailable, request a separately approved one-time current kit rather than install paid tools or reuse the old executable.

```powershell
git clone https://github.com/Sonkhe-Shongwe/RentalStudio-Development.git RentalStudio-review-147
cd RentalStudio-review-147
git checkout --detach a1d0a91275a36d1bb5a6d1aea4d0e5e79b770fc1
git rev-parse HEAD
cmake -S . -B build/ci -G "Visual Studio 17 2022" -A x64 "-DCMAKE_PREFIX_PATH=$env:QT_ROOT_DIR" -DBUILD_TESTING=ON -DBUILD_QTQUICK_P2_SPIKE=ON -DBUILD_P7_SQLITE_SANDBOX=ON -DBUILD_R2_INTER_FONT_TRIAL=ON
cmake --build build/ci --config Release --parallel 2
$exe = (Resolve-Path .\build\ci\spikes\qtquick_p2\Release\rental_studio_qtquick_spike.exe).Path
$work = Join-Path $env:TEMP ("rental-review-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null
Start-Process -FilePath $exe -WorkingDirectory $work
# Close the first instance before launching the primary mode.
Start-Process -FilePath $exe -ArgumentList "--persistent-sqlite-demo" -WorkingDirectory $work
```

Stop on any failed command; launch from Qt Creator with the same kit and target if dependencies are not available on PATH. The explicit SQLite mode writes local fictional data; use only a new disposable directory. These are source-pinned CI-equivalent instructions, not locally executed in this session.

## Review checklist

1. Original car/three-green-stripe mark, rail, editorial Overview, priority image and actual metrics. Compare the two desktop sizes and expanded/collapsed navigation.
2. Vehicles: search C001, gallery/table, select, inspect reference/credit, view full, add/change/restore only with fictional test photo if desired. Check keyboard focus and action reachability.
3. Rentals: select R001 and review details. Book C001 for three days from a fresh fixture, preview R1350, use fictional customer if enabled and choose checkout condition if required, confirm, then return and check history and restored availability. Check cancel and stale/refusal feedback. No real data.
4. Primary SQLite: reservations, rental operations and reports; scroll to lower selectors and actions, inspect full button labels, open and close with keyboard, verify reviewed report and fictional boundary. Check persistence on reopening disposable directory.
5. Report accepted or rejected workspaces and concrete defects. This request concerns E1-01..05 only; E4-03 visual consistency, E0-03/E4-01/E4-02 physical, E4-04 final acceptance, final brand and release remain separate.

No new formal acceptance points until evidence and explicit owner review are reconciled. Existing [physical protocol](E4_PHYSICAL_OWNER_RUNBOOK.md) remains binding; its old baseline commands are historical for the pre-reconstruction build and must be re-pinned before physical work.

## Checkpoint 149: new kit authorized

[DEC-031](DECISION_REGISTER.md) grants a new temporary one-time kit. Availability and exact verification are in the [live state](../../CONTINUATION_STATE.json). Once verified, extract the entire ZIP and use Launch-Rental-Studio.cmd (temporary fictional demo) or Check-Rental-Studio.cmd (eight functional checks). For the primary fictional SQLite mode, run in PowerShell from the extracted folder:

```powershell
$exe = (Resolve-Path .\RentalStudioP2Review.exe).Path
$work = Join-Path $env:TEMP ("rental-review-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null
Start-Process -FilePath $exe -ArgumentList "--persistent-sqlite-demo" -WorkingDirectory $work
```

Compatible x64 Visual C++ runtime required; no installer or final release. Preserve bundled DLLs and fictional fixtures. The original source build instructions remain fallback. Do not reuse the older kit as current evidence.

## Checkpoint 151: verified current kit

[Download the verified Windows QA ZIP](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49021394205/artifacts/16636424458) before 2026-12-15 20:29:04 UTC. [Exact verification](E1_QA_KIT_VERIFICATION_151.json). Run the checklist above in both fictional modes; archive SHA-256 `57bb164f2f5b5ce58246ceeab10f2f348dd8b0b7aeb877c3b7729d41f76bf9ae`, executable SHA-256 `1e4517d36ea2f5bc5a2d7ba9d9b44d2d71edd640273799cbb8e6c46197c1e143`. No installer or release; retain all bundled files. DEC-032 consumed. Native owner review is the active gate.
