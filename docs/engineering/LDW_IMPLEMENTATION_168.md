# LDW | Native preview foundation (checkpoint 168)

Authority: [DEC-038](DECISION_REGISTER.md), [LDW v1.0](LDW_DIRECTIVE.md). Current status: [continuation state](../../CONTINUATION_STATE.json). Parent: `a0523b0b8d4f2e2e269899758bae91656102e445`.

## Delivered source

- Explicit `--ldw-preview <absolute-directory>` loads local Main.qml using the existing QQmlApplicationEngine, context bindings, image provider and embedded resources. The normal embedded loadFromModule path is unchanged. Preview uses the same disposable fictional 131-vehicle portfolio, not persistent SQLite or arbitrary customer data. Conflicting launch flags are refused. Failed QML loads do not silently fall back. The native title identifies LIVE mode.
- [Launcher](../../tools/ldw.py) creates a separate build/workspace from an explicitly selected clean source checkout, records backend commit and executable SHA-256, materializes tracked QML bytes from pinned Git commits, synchronizes compatible deltas via user-triggered fetch, refreshes by controlled relaunch, and rolls back to an explicitly marked reviewed revision. It does not reset or checkout over unpublished work. Compatibility is a conservative changed-path gate, not proof that any QML change is semantically safe.
- [Native regression](../../tests/ldw_native_preview.py) attempts two successive external QML title edits and A/B/A rollback using one executable, checks real fictional fleet/rental counts and original fixture bytes, rejects missing/invalid QML and conflicting persistent mode. Exact native inventory now expects 150 baseline + 4 E2 + 1 LDW = 155 tests. This is a test implementation, not a passed test claim.

## Owner-local bootstrap (after native CI passes)

Prerequisites: existing Git, Python 3.9+, CMake, compatible C++ compiler and Qt 6.5+ (prefer the existing CI Qt 6.8.3 MSVC x64 setup, including Quick, QuickControls2, QuickDialogs2, Test and Sql). No automatic software install or paid resources. Use a separate clean checkout of this public development repository at the verified LDW revision, not the showcase or original working tree. Choose a workspace outside that checkout.

From the dedicated checkout in PowerShell, substitute your actual existing Qt prefix and separate directory:

```powershell
$repo = (Get-Location).Path
$work = Join-Path (Split-Path $repo -Parent) 'RENTinMOTION-Live'
$qt = 'C:\Qt\6.8.3\msvc2022_64'
python tools/ldw.py --repo "$repo" --workspace "$work" --qt-prefix "$qt" bootstrap
python tools/ldw.py --repo "$repo" --workspace "$work" launch
```

Close the native application normally before another command. Review first, then run the same command with action `mark-good` instead of `launch`. Use `sync` to stage compatible latest main, `refresh` to sync and relaunch, `rollback` then `launch` to return to the marked revision, or `diagnostics` to display exact backend/interface identity. A native/resource/module inventory change requires a new explicit compatible build; update the dedicated source checkout by clean fast-forward only, then use `rebuild` with the existing Qt prefix. Source-only visual iterations need no full bundle. A failed sync leaves the prior active state; failed launch is visible and requires rollback or correction, not silent fallback. Run commands sequentially.

The workspace, build and versioned QML snapshots persist. Fictional demo transactions are deliberately reset on refresh at this initial stage; persistent fictional SQLite preview integration is not included. Normal QA remains embedded, and formal owner performance checks must use the normal verified build. A preview title change is only a minimal native load proof, not full aesthetic or interaction acceptance.

## Evidence and remaining work

At staging, prior automatic run 133 was successful; run 134 was in progress. Existing verified kit 166 and source 163 evidence remain historical and unchanged. The execution environment could not resolve github.com for a local clone, and lacks native Qt tooling; no local C++ compilation, actual launcher execution, physical display measurements or owner-local demonstration performed. The connector can publish source; ordinary automatic CI supplies the next native verification. No manual dispatch, new package, new acceptance credit or release. Reconcile CI and any failures, verify launcher behavior and demonstrate real owner-local visual deltas and domain actions before LDW closure.

Documentation verification at publication: targeted repository tree/pointer, weighted totals and changed-link checks; full Python validator not run in the unavailable complete checkout.
