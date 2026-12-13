# Prepare a local portable candidate from the existing verified QA build.
# Run from RIM-LDW. No downloads, installation or publication.
[CmdletBinding()]
param([string]$WorkspaceRoot = (Get-Location).Path)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$source = 'bdcdb5627b699fbaa44136c4666dee5fa8b1a2a1'
$expected = '86b92d44c2f345dd6de6322bbf91d40c3be0f4be37fd0d9dfa3b7ad214f557d6'
$qa = (Resolve-Path -LiteralPath (Join-Path $WorkspaceRoot 'QA-Source')).Path
$build = (Resolve-Path -LiteralPath (Join-Path $WorkspaceRoot 'Workspace\QA-Build')).Path
$head = (& git -C $qa rev-parse HEAD | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $head -ne $source) { throw 'Unexpected QA source.' }
$dirty = @(& git -C $qa status --porcelain)
if ($LASTEXITCODE -ne 0 -or $dirty.Count -ne 0) { throw 'QA source not clean.' }
$exe = @(Get-ChildItem -LiteralPath $build -Recurse -File -Filter rental_studio_qtquick_spike.exe)
if ($exe.Count -ne 1) { throw 'Expected exactly one existing QA executable.' }
if ((Get-FileHash -LiteralPath $exe[0].FullName).Hash.ToLowerInvariant() -ne $expected) { throw 'QA digest mismatch.' }
$cache = @{}
foreach ($line in (Get-Content -LiteralPath (Join-Path $build 'CMakeCache.txt'))) {
    if ($line -match '^([^/#:][^:]*):[^=]+=(.*)$') { $cache[$matches[1]] = $matches[2] }
}
foreach ($key in @('Qt6_DIR','CMAKE_CXX_COMPILER','CMAKE_HOME_DIRECTORY')) {
    if (-not $cache.ContainsKey($key)) { throw "Missing cache entry: $key" }
}
if ((Resolve-Path -LiteralPath $cache['CMAKE_HOME_DIRECTORY']).Path -ne $qa) { throw 'CMake source mismatch.' }
$qtRoot = Split-Path (Split-Path (Split-Path $cache['Qt6_DIR']))
$qtBin = Join-Path $qtRoot 'bin'
$deploy = Join-Path $qtBin 'windeployqt.exe'
$compilerBin = Split-Path $cache['CMAKE_CXX_COMPILER']
if (-not (Test-Path -LiteralPath $deploy -PathType Leaf)) { throw 'Existing Qt deploy tool unavailable.' }
$work = Join-Path $WorkspaceRoot ('Workspace\ReleaseCandidate-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
$stage = Join-Path $work 'Package'
$test = Join-Path $work 'Verification'
[void](New-Item -ItemType Directory -Path $work)
[void](New-Item -ItemType Directory -Path $stage)
[void](New-Item -ItemType Directory -Path (Join-Path $stage 'demo'))
[void](New-Item -ItemType Directory -Path (Join-Path $stage 'notices'))
$stagedExe = Join-Path $stage 'RentalStudioP2Review.exe'
Copy-Item -LiteralPath $exe[0].FullName -Destination $stagedExe
foreach ($name in @('vehicles.txt','rentals.txt')) {
    Copy-Item -LiteralPath (Join-Path $qa "demo\$name") -Destination (Join-Path $stage 'demo')
}
Copy-Item -LiteralPath (Join-Path $qa 'spikes\qtquick_p2\Check-Rental-Studio.cmd') -Destination $stage
$source | Set-Content -LiteralPath (Join-Path $stage 'SOURCE_COMMIT.txt') -Encoding ASCII
foreach ($name in @('docs\ASSET_CREDITS.md','spikes\cobalt_d2\catalogue.json','spikes\qtquick_p2\assets\r2_icons\LICENSE-LUCIDE.txt','spikes\qtquick_p2\assets\r2_fonts\INTER_OFL.txt')) {
    Copy-Item -LiteralPath (Join-Path $qa $name) -Destination (Join-Path $stage 'notices')
}
@('RENTinMOTION local release candidate; fictional data only.',
  'Run RentalStudioP2Review.exe for reset demo. Run Check-Rental-Studio.cmd for verification.',
  'Separate opt-in --persistent-sqlite-demo writes a dedicated fictional workspace.',
  'UNPUBLISHED: final dependency/application licences, rights and clean offline verification pending.') |
    Set-Content -LiteralPath (Join-Path $stage 'README.txt') -Encoding UTF8
$oldPath = $env:Path
$envNames = @('QT_SCALE_FACTOR','QT_QPA_PLATFORM','QT_PLUGIN_PATH','QML_IMPORT_PATH','QML2_IMPORT_PATH','QT_QPA_PLATFORM_PLUGIN_PATH','QT_QUICK_BACKEND')
$saved = @{}
foreach ($name in $envNames) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
    [Environment]::SetEnvironmentVariable($name,$null,'Process')
}
try {
    $env:Path = "$compilerBin;$qtBin;$oldPath"
    & $deploy --release --compiler-runtime --qmldir (Join-Path $qa 'spikes\qtquick_p2') $stagedExe
    if ($LASTEXITCODE -ne 0) { throw 'Qt deployment failed.' }
    $stagedHash = (Get-FileHash -LiteralPath $stagedExe).Hash.ToLowerInvariant()
    $entries = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName | ForEach-Object {
        [ordered]@{path=$_.FullName.Substring($stage.Length+1).Replace('\','/');sha256=(Get-FileHash -LiteralPath $_.FullName).Hash.ToLowerInvariant();bytes=$_.Length}
    })
    $manifest = [ordered]@{source=$source;original_executable_sha256=$expected;staged_executable_sha256=$stagedHash;files=$entries}
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $stage 'RELEASE_CANDIDATE_HASHES.json') -Encoding UTF8
    Copy-Item -LiteralPath $stage -Destination $test -Recurse
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem"
    & (Join-Path $test 'Check-Rental-Studio.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'Packaged functional check failed; evidence preserved.' }
    $reports = @(Get-ChildItem -LiteralPath $test -Directory -Filter 'functional-check-evidence-*')
    if ($reports.Count -ne 1) { throw 'Expected one packaged verification report.' }
    $lines = @(Get-Content -LiteralPath (Join-Path $reports[0].FullName 'RESULTS.txt'))
    if (@($lines | Where-Object {$_ -match '^.+: PASS$'}).Count -ne 8 -or $lines -notcontains 'FINAL: PASS - all eight checks exited 0') { throw 'Incomplete packaged results.' }
    $report = [ordered]@{source=$source;original_executable_sha256=$expected;staged_executable_sha256=$stagedHash;manifest_sha256=(Get-FileHash -LiteralPath (Join-Path $stage 'RELEASE_CANDIDATE_HASHES.json')).Hash.ToLowerInvariant();packaged_files=$entries.Count;functional_checks_passed=8;result='PASS_LOCAL_RELOCATED';clean_windows_certified=$false;offline_certified=$false;publication_authorized=$false;results=$lines}
    $json = $report | ConvertTo-Json -Depth 5
    $json | Set-Content -LiteralPath (Join-Path $work 'SUMMARY.json') -Encoding UTF8
    Write-Host 'LOCAL RELEASE CANDIDATE VERIFIED; CLEAN/OFFLINE AND FINAL NOTICES PENDING.'
    Write-Host "Candidate folder: $stage"
    $json
} finally {
    $env:Path = $oldPath
    foreach ($name in $envNames) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
}
