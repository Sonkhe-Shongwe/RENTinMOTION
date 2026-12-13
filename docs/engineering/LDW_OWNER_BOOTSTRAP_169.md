# LDW | Owner-local bootstrap handoff (checkpoint 169)

Authority: [DEC-038](DECISION_REGISTER.md), [LDW](LDW_DIRECTIVE.md). Current status: [state](../../CONTINUATION_STATE.json). Hosted native evidence: [run 135](LDW_NATIVE_VERIFICATION_169.json). Implementation: [checkpoint 168](LDW_IMPLEMENTATION_168.md).

## First action: identify existing tooling

No software installation is implied. In PowerShell on the owner machine, run this read-only prerequisite check:

```powershell
Get-Command git, python, cmake -ErrorAction SilentlyContinue |
    Select-Object Name, Source
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (Test-Path $vswhere) {
    & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
}
Get-ChildItem 'C:\Qt' -Filter Qt6Config.cmake -Recurse -File -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty FullName
```

Report output, including any existing Qt prefix outside C:\Qt. Nothing is installed or changed. A Qt Creator installation by itself does not establish a compatible MSVC kit. Use Qt 6.8.3 MSVC x64 to match CI where already available; other Qt 6.5+ installations need actual build proof. If tooling is absent, stop before installation or a new QA kit and resolve the authorized R0 bootstrap route with the owner.

## Once prerequisites are established

Use a new dedicated clean source checkout, never the original development tree or the curated showcase. Follow the [bootstrap commands](LDW_IMPLEMENTATION_168.md). Build once, launch LIVE, close normally and mark a reviewed revision good. Capture the launcher diagnostics with backend commit, active revision and executable SHA-256; do not publish local absolute paths or personal data. Verify Overview/Fleet/Rentals navigation, one fictional booking and return, and unchanged original fixture bytes. For two subsequent compatible visual-only Git deltas, use sync and refresh, then rollback and launch, collecting same-executable identity and owner-observed UI changes. Do not treat the hosted title-only test as this owner-local demonstration. Report failed commands and preserve local unpublished work. Formal QA uses the normal embedded build; LIVE transactions reset on refresh.

No new full package, spending, installation, manual CI dispatch or release is authorized. LDW is unweighted. The original physical runbook and separate approvals remain binding.
