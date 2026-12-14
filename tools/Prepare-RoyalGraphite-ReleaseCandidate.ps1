# Prepare the owner-approved Royal Graphite candidate locally (DEC-054).
# Existing Git/Qt/CMake only. No installation, network-dependent runtime or publication.
[CmdletBinding()]
param([string]$WorkspaceRoot = (Get-Location).Path)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Windows staging requires the existing Windows toolchain.' }
$source = '35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df'
$WorkspaceRoot = (Resolve-Path -LiteralPath $WorkspaceRoot).Path
$seedRepo = (Resolve-Path -LiteralPath (Join-Path $WorkspaceRoot 'Source-RoyalGraphite-QA')).Path
$seedWork = (Resolve-Path -LiteralPath (Join-Path $WorkspaceRoot 'Workspace-RoyalGraphite-QA')).Path
$qa = Join-Path $WorkspaceRoot 'RC-Source'
$releaseWork = Join-Path $WorkspaceRoot 'RC-Work'
function Assert-Source([string]$Repo) {
    $remote = (& git -C $Repo remote get-url origin | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $remote.TrimEnd('/') -notin @('https://github.com/sonkhe-shongwe/rentalstudio-development','https://github.com/sonkhe-shongwe/rentalstudio-development.git','git@github.com:sonkhe-shongwe/rentalstudio-development.git','git@github.com:sonkhe-shongwe/rentalstudio-development')) { throw 'Unexpected repository origin.' }
    $head = (& git -C $Repo rev-parse HEAD | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $head -ne $source) { throw 'Unexpected release source; preserve existing checkout.' }
    $dirty = @(& git -C $Repo status --porcelain --untracked-files=all)
    if ($LASTEXITCODE -ne 0 -or $dirty.Count -ne 0) { throw 'Release source not clean; no reset or overwrite.' }
}
$remote = (& git -C $seedRepo remote get-url origin | Out-String).Trim().ToLowerInvariant()
if ($LASTEXITCODE -ne 0 -or $remote.TrimEnd('/') -notin @('https://github.com/sonkhe-shongwe/rentalstudio-development','https://github.com/sonkhe-shongwe/rentalstudio-development.git','git@github.com:sonkhe-shongwe/rentalstudio-development.git','git@github.com:sonkhe-shongwe/rentalstudio-development')) { throw 'Unexpected seed origin.' }
if (-not (Test-Path -LiteralPath $qa)) {
    & git -C $seedRepo fetch origin refs/heads/main
    if ($LASTEXITCODE -ne 0) { throw 'Git synchronization failed.' }
    & git -C $seedRepo merge-base --is-ancestor $source FETCH_HEAD
    if ($LASTEXITCODE -ne 0) { throw 'Approved revision is not in fetched main history.' }
    & git -C $seedRepo worktree add --detach $qa $source
    if ($LASTEXITCODE -ne 0) { throw 'Release worktree creation failed.' }
}
Assert-Source $qa
$qa = (Resolve-Path -LiteralPath $qa).Path
$statePath = Join-Path $releaseWork 'state.json'
if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
    & python -B (Join-Path $qa 'tools\ldw.py') --repo $qa --workspace $releaseWork --reuse-workspace $seedWork --branch main --revision $source rebuild
    if ($LASTEXITCODE -ne 0) { throw 'Pinned native build failed; preserve logs and build directory. No automatic retry.' }
}
Assert-Source $qa
$state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
if ($state.backend -ne $source -or $state.active -ne $source) { throw 'Release backend identity differs; no automatic rebuild.' }
$build = (Resolve-Path -LiteralPath $state.build_dir).Path
$exePath = (Resolve-Path -LiteralPath $state.exe).Path
$workPath = (Resolve-Path -LiteralPath $releaseWork).Path
if (-not $build.StartsWith($workPath + [IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -or -not $exePath.StartsWith($build + [IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($exePath) -ne 'rental_studio_qtquick_spike.exe') { throw 'Release executable/build not owned by the release workspace.' }
$expected = [string]$state.exe_sha256
if ($expected -notmatch '^[0-9a-fA-F]{64}$' -or (Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected.ToLowerInvariant()) { throw 'Release executable digest mismatch.' }
$expected = $expected.ToLowerInvariant()
$exe = Get-Item -LiteralPath $exePath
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
$work = Join-Path $WorkspaceRoot ('RC-Work\ReleaseCandidate-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
$stage = Join-Path $work 'Package'
$test = Join-Path $work 'Verification'
[void](New-Item -ItemType Directory -Path $work)
[void](New-Item -ItemType Directory -Path $stage)
[void](New-Item -ItemType Directory -Path (Join-Path $stage 'demo'))
[void](New-Item -ItemType Directory -Path (Join-Path $stage 'notices'))
$stagedExe = Join-Path $stage 'RentalStudioP2Review.exe'
Copy-Item -LiteralPath $exe.FullName -Destination $stagedExe
foreach ($name in @('vehicles.txt','rentals.txt')) {
    Copy-Item -LiteralPath (Join-Path $qa "demo\$name") -Destination (Join-Path $stage 'demo')
}
Copy-Item -LiteralPath (Join-Path $qa 'spikes\qtquick_p2\Check-Rental-Studio.cmd') -Destination $stage
$source | Set-Content -LiteralPath (Join-Path $stage 'SOURCE_COMMIT.txt') -Encoding ASCII
foreach ($name in @('docs\ASSET_CREDITS.md','spikes\cobalt_d2\catalogue.json','spikes\qtquick_p2\assets\r2_icons\LICENSE-LUCIDE.txt','spikes\qtquick_p2\assets\r2_fonts\INTER_OFL.txt')) {
    Copy-Item -LiteralPath (Join-Path $qa $name) -Destination (Join-Path $stage 'notices')
}
@('RENTinMOTION local release candidate; sample data only.',
  'Run RentalStudioP2Review.exe for the reset-on-exit demonstration. Run Check-Rental-Studio.cmd for verification.',
  'Separate opt-in --persistent-sqlite-demo writes a dedicated fictional workspace.',
  'UNPUBLISHED: final dependency/application licences, rights and clean offline verification pending.') |
    Set-Content -LiteralPath (Join-Path $stage 'README.txt') -Encoding UTF8
$oldPath = $env:Path
$envNames = @('QT_SCALE_FACTOR','QT_SCREEN_SCALE_FACTORS','QT_ENABLE_HIGHDPI_SCALING','QT_SCALE_FACTOR_ROUNDING_POLICY','QT_QPA_PLATFORM','QT_PLUGIN_PATH','QML_IMPORT_PATH','QML2_IMPORT_PATH','QT_QPA_PLATFORM_PLUGIN_PATH','QT_QUICK_BACKEND')
$saved = @{}
foreach ($name in $envNames) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
    [Environment]::SetEnvironmentVariable($name,$null,'Process')
}
try {
    $env:Path = "$compilerBin;$qtBin;$oldPath"
    & $deploy --release --compiler-runtime --qmldir (Join-Path $qa 'spikes\qtquick_p2') $stagedExe
    if ($LASTEXITCODE -ne 0) { throw 'Qt deployment failed.' }
    Assert-Source $qa
    if ((Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Original executable changed during staging.' }
    $stagedHash = (Get-FileHash -LiteralPath $stagedExe).Hash.ToLowerInvariant()
    $entries = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName | ForEach-Object {
        [ordered]@{path=$_.FullName.Substring($stage.Length+1).Replace('\','/');sha256=(Get-FileHash -LiteralPath $_.FullName).Hash.ToLowerInvariant();bytes=$_.Length}
    })
    $manifest = [ordered]@{source=$source;original_executable_sha256=$expected;staged_executable_sha256=$stagedHash;files=$entries}
    $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $stage 'RELEASE_CANDIDATE_HASHES.json') -Encoding UTF8
    Copy-Item -LiteralPath $stage -Destination $test -Recurse
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem"
    # Fixed-resolution native screenshot checks need a deterministic 1x Qt
    # test process. The original CMD clears QT_SCALE_FACTOR but leaves this
    # explicit Qt 6 high-DPI opt-out intact. Child QProcess instances inherit it.
    # Match the existing native CTest software backend. No OS or app setting changes.
    $env:QT_ENABLE_HIGHDPI_SCALING = '0'
    $env:QT_QUICK_BACKEND = 'software'
    Write-Host 'Verification only: Qt automatic DPI scaling disabled; software rendering.'
    & (Join-Path $test 'Check-Rental-Studio.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'Packaged functional check failed; evidence preserved.' }
    $reports = @(Get-ChildItem -LiteralPath $test -Directory -Filter 'functional-check-evidence-*')
    if ($reports.Count -ne 1) { throw 'Expected one packaged verification report.' }
    $lines = @(Get-Content -LiteralPath (Join-Path $reports[0].FullName 'RESULTS.txt') | ForEach-Object { [string]$_ })
    if (@($lines | Where-Object {$_ -match '^.+: PASS$'}).Count -ne 8 -or $lines -notcontains 'FINAL: PASS - all eight checks exited 0') { throw 'Incomplete packaged results.' }
    # Verify the untouched package after checks on the separate verification copy.
    foreach ($entry in $entries) {
        $item = Join-Path $stage $entry.path
        if ((Get-Item -LiteralPath $item).Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $item -Algorithm SHA256).Hash.ToLowerInvariant() -ne $entry.sha256) { throw "Staged manifest mismatch: $($entry.path)" }
    }
    $report = [ordered]@{source=$source;original_executable_sha256=$expected;staged_executable_sha256=$stagedHash;manifest_sha256=(Get-FileHash -LiteralPath (Join-Path $stage 'RELEASE_CANDIDATE_HASHES.json')).Hash.ToLowerInvariant();packaged_files=$entries.Count;functional_checks_passed=8;result='PASS_LOCAL_RELOCATED';display_condition='Qt automatic DPI scaling disabled for tests; software backend; fixed-pixel assertions retained';native_display_scaling_certified=$false;clean_windows_certified=$false;offline_certified=$false;publication_authorized=$false;results=$lines}
    $json = $report | ConvertTo-Json -Depth 5
    $json | Set-Content -LiteralPath (Join-Path $work 'SUMMARY.json') -Encoding UTF8
    Write-Host 'LOCAL RELEASE CANDIDATE VERIFIED; CLEAN/OFFLINE AND FINAL NOTICES PENDING.'
    Write-Host "Candidate folder: $stage"
    $json
} finally {
    $env:Path = $oldPath
    foreach ($name in $envNames) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
}
