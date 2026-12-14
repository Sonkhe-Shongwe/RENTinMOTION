# Resume the existing staged package with a deterministic native test environment.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$CandidateRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$source = '35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df'
$root = (Resolve-Path -LiteralPath $CandidateRoot).Path
$stage = Join-Path $root 'Package'
$manifestPath = Join-Path $stage 'RELEASE_CANDIDATE_HASHES.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
if ($manifest.source -ne $source -or (Get-Content -LiteralPath (Join-Path $stage 'SOURCE_COMMIT.txt') -Raw).Trim() -ne $source) { throw 'Package source mismatch.' }
$state = Get-Content -LiteralPath (Join-Path (Split-Path $root -Parent) 'state.json') -Raw | ConvertFrom-Json
if ($state.backend -ne $source -or $state.exe_sha256 -ne $manifest.original_executable_sha256 -or (Get-FileHash -LiteralPath $state.exe -Algorithm SHA256).Hash.ToLowerInvariant() -ne $manifest.original_executable_sha256) { throw 'Original executable identity mismatch.' }
function Assert-Package([string]$Folder) {
    $prefix = (Resolve-Path -LiteralPath $Folder).Path + [IO.Path]::DirectorySeparatorChar
    $files = @(Get-ChildItem -LiteralPath $Folder -Recurse -File)
    if ($files.Count -ne @($manifest.files).Count + 1) { throw 'Unexpected package file inventory.' }
    foreach ($entry in $manifest.files) {
        $path = [IO.Path]::GetFullPath((Join-Path $Folder $entry.path))
        if (-not $path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) { throw 'Manifest path escapes package.' }
        if ((Get-Item -LiteralPath $path).Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne $entry.sha256) { throw "Package digest mismatch: $($entry.path)" }
    }
    if ((Get-FileHash -LiteralPath (Join-Path $Folder 'RentalStudioP2Review.exe') -Algorithm SHA256).Hash.ToLowerInvariant() -ne $manifest.staged_executable_sha256) { throw 'Staged executable digest mismatch.' }
}
Assert-Package $stage
$manifestHash = (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
$test = Join-Path $root ('Verification-Qt1x-' + [guid]::NewGuid().ToString('N').Substring(0,8))
Copy-Item -LiteralPath $stage -Destination $test -Recurse
Assert-Package $test
$oldPath = $env:Path
$envNames = @('QT_SCALE_FACTOR','QT_SCREEN_SCALE_FACTORS','QT_ENABLE_HIGHDPI_SCALING','QT_SCALE_FACTOR_ROUNDING_POLICY','QT_QPA_PLATFORM','QT_PLUGIN_PATH','QML_IMPORT_PATH','QML2_IMPORT_PATH','QT_QPA_PLATFORM_PLUGIN_PATH','QT_QUICK_BACKEND')
$saved = @{}
foreach ($name in $envNames) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
    [Environment]::SetEnvironmentVariable($name,$null,'Process')
}
try {
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem"
    # Fixed-resolution native screenshot checks need a deterministic 1x Qt
    # test process. The original CMD clears QT_SCALE_FACTOR but leaves this
    # explicit Qt 6 high-DPI opt-out intact. Child QProcess instances inherit it.
    # Match the existing native CTest software backend. No OS or app setting changes.
    $env:QT_ENABLE_HIGHDPI_SCALING = '0'
    $env:QT_QUICK_BACKEND = 'software'
    Write-Host 'Verification only: Qt automatic DPI scaling disabled; software rendering.'
    & (Join-Path $test 'Check-Rental-Studio.cmd')
    if ($LASTEXITCODE -ne 0) { throw "Packaged check failed; see $test. Original package and previous evidence retained." }
    $reports = @(Get-ChildItem -LiteralPath $test -Directory -Filter 'functional-check-evidence-*')
    if ($reports.Count -ne 1) { throw 'Expected exactly one new verification report.' }
    $lines = @(Get-Content -LiteralPath (Join-Path $reports[0].FullName 'RESULTS.txt') | ForEach-Object { [string]$_ })
    if (@($lines | Where-Object {$_ -match '^.+: PASS$'}).Count -ne 8 -or $lines -notcontains 'FINAL: PASS - all eight checks exited 0') { throw 'Incomplete packaged results.' }
    Assert-Package $stage
    if ((Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $manifestHash) { throw 'Original manifest changed.' }
    $report = [ordered]@{source=$source;original_executable_sha256=$manifest.original_executable_sha256;staged_executable_sha256=$manifest.staged_executable_sha256;manifest_sha256=$manifestHash;packaged_files=@($manifest.files).Count;functional_checks_passed=8;result='PASS_LOCAL_RELOCATED';display_condition='Qt automatic DPI scaling disabled for tests; software backend; fixed-pixel assertions retained';native_display_scaling_certified=$false;clean_windows_certified=$false;offline_certified=$false;publication_authorized=$false;results=$lines;verification_folder=$test}
    $json = $report | ConvertTo-Json -Depth 5
    $json | Set-Content -LiteralPath (Join-Path $test 'SUMMARY.json') -Encoding UTF8
    $json
} finally {
    $env:Path = $oldPath
    foreach ($name in $envNames) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
}
