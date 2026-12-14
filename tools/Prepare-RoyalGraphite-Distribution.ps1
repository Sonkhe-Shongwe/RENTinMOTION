# DEC-055: derivative distribution candidate only. No native build or deployment.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$CandidateRoot,
    [Parameter(Mandatory=$true)][string]$ToolRepo,
    [Parameter(Mandatory=$true)][ValidatePattern('^[a-f0-9]{40}$')][string]$NoticeRevision
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$source = '35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df'
$exeHash = '87e2c3836dc9bed3a85faafdad6abf51a4f6315e906425655af6e783abe3c51e'
$originalManifestHash = '0d7cb834981913dba1dd92d5e16cc9a280e76e787f86c4c34a20faca477628ee'
$root = (Resolve-Path -LiteralPath $CandidateRoot).Path
$repo = (Resolve-Path -LiteralPath $ToolRepo).Path
$original = Join-Path $root 'Package'
$originalManifest = Join-Path $original 'RELEASE_CANDIDATE_HASHES.json'
function Hash([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
if ((Hash $originalManifest) -ne $originalManifestHash) { throw 'Original manifest identity differs.' }
$m = Get-Content -Raw -LiteralPath $originalManifest | ConvertFrom-Json
if ($m.source -ne $source -or $m.staged_executable_sha256 -ne $exeHash -or @($m.files).Count -ne 1446) { throw 'Original manifest fields differ.' }
function SafePath([string]$Folder,[string]$Relative) {
    $prefix = [IO.Path]::GetFullPath($Folder).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $p = [IO.Path]::GetFullPath((Join-Path $Folder $Relative))
    if (-not $p.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) { throw 'Manifest path outside package.' }
    $p
}
function Assert-Inventory([string]$Folder,$Manifest,[string]$ManifestName) {
    $files = @(Get-ChildItem -LiteralPath $Folder -Recurse -File)
    if ($files.Count -ne @($Manifest.files).Count + 1) { throw 'Package inventory count differs.' }
    $seen = @{}
    foreach ($e in $Manifest.files) {
        $p = SafePath $Folder $e.path
        if ($seen.ContainsKey($p) -or $e.path -eq $ManifestName) { throw 'Duplicate or self-referential manifest entry.' }
        $seen[$p] = $true
        if ((Get-Item -LiteralPath $p).Length -ne $e.bytes -or (Hash $p) -ne $e.sha256) { throw "File integrity failed: $($e.path)" }
    }
    if ((Hash (Join-Path $Folder 'RentalStudioP2Review.exe')) -ne $exeHash) { throw 'Executable hash differs.' }
}
Assert-Inventory $original $m 'RELEASE_CANDIDATE_HASHES.json'
$state = Get-Content -LiteralPath (Join-Path (Split-Path $root -Parent) 'state.json') -Raw | ConvertFrom-Json
if ($state.backend -ne $source -or $state.exe_sha256 -ne $exeHash -or (Hash $state.exe) -ne $exeHash) { throw 'Build state identity differs.' }
$qt = (Resolve-Path -LiteralPath $state.qt_prefix).Path
$cxx = (Resolve-Path -LiteralPath $state.toolchain.cxx).Path
$compilerBin = Split-Path $cxx -Parent
$objdump = Join-Path $compilerBin 'objdump.exe'
if (-not (Test-Path -LiteralPath $objdump -PathType Leaf)) { throw 'Existing MinGW objdump missing; no installation attempted.' }
$qtVersion = (Get-Item -LiteralPath (Join-Path $original 'Qt6Core.dll')).VersionInfo.FileVersion
if ($qtVersion -ne '6.10.2.0') { throw 'Unexpected Qt runtime version.' }
$work = Join-Path $root ('Distribution-' + [guid]::NewGuid().ToString('N').Substring(0,8))
$stage = Join-Path $work 'Package'
$test = Join-Path $work 'Verification'
[void](New-Item -ItemType Directory -Path $stage -Force)
$exclude = @($m.files | Where-Object { $_.path -match '^qmltooling/' -or $_.path -eq 'Qt6Quick3DUtils.dll' })
if ($exclude.Count -ne 13 -or @($exclude | Where-Object { $_.path -notmatch '^(qmltooling/qmldbg_[^/]+\.dll|Qt6Quick3DUtils\.dll)$' }).Count -ne 0) { throw 'Unexpected profiling file inventory; preserve original and inspect.' }
$removedNames = @($exclude | ForEach-Object { [IO.Path]::GetFileName($_.path) })
foreach ($e in $m.files) {
    if ($e.path -in $exclude.path) { continue }
    $dest = SafePath $stage $e.path
    $dir = Split-Path $dest -Parent
    if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
    Copy-Item -LiteralPath (SafePath $original $e.path) -Destination $dest
    if ((Hash $dest) -ne $e.sha256) { throw "Copied payload differs: $($e.path)" }
}
# Check import tables of every retained PE before testing. Optional database
# drivers may reference external vendor clients not bundled in the demo.
$pes = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Where-Object { $_.Extension -in @('.dll','.exe') })
$known = @($pes.Name)
$unresolved = @()
foreach ($pe in $pes) {
    $output = @(& $objdump -p $pe.FullName 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "PE inspection failed: $($pe.Name)" }
    foreach ($line in $output) {
        if ([string]$line -match 'DLL Name:\s*(\S+)') {
            $name = $Matches[1]
            if ($name -in $removedNames) { throw "Retained binary $($pe.Name) imports excluded $name." }
            if ($name -notin $known -and $name -notmatch '^(api-ms-|ext-ms-)' -and -not (Test-Path -LiteralPath (Join-Path "$env:SystemRoot\System32" $name))) {
                $unresolved += "$($pe.Name): $name"
            }
        }
    }
}
# Export exact committed notice bytes without altering any source checkout.
$zip = Join-Path $work 'NoticeSource.zip'
$noticeSource = Join-Path $work 'NoticeSource'
& git -C $repo archive --format=zip -o $zip $NoticeRevision -- LICENSE THIRD_PARTY_NOTICES.md docs/engineering/release-notices docs/engineering/ROYAL_GRAPHITE_REFERENCE_ATTRIBUTIONS_236.md
if ($LASTEXITCODE -ne 0) { throw 'Notice export failed.' }
Expand-Archive -LiteralPath $zip -DestinationPath $noticeSource
$notices = Join-Path $stage 'notices'
Copy-Item -LiteralPath (Join-Path $noticeSource 'LICENSE') -Destination $stage
Copy-Item -LiteralPath (Join-Path $noticeSource 'THIRD_PARTY_NOTICES.md') -Destination $notices
Copy-Item -LiteralPath (Join-Path $noticeSource 'docs/engineering/ROYAL_GRAPHITE_REFERENCE_ATTRIBUTIONS_236.md') -Destination $notices
Copy-Item -LiteralPath (Join-Path $noticeSource 'docs/engineering/release-notices') -Destination (Join-Path $notices 'runtime-licenses') -Recurse
# Preserve installed build-specific SBOMs for the relevant module families.
$sbom = Join-Path $qt 'sbom'
$sboms = @()
if (Test-Path -LiteralPath $sbom -PathType Container) {
    $sboms = @(Get-ChildItem -LiteralPath $sbom -File -Recurse | Where-Object { $_.Name -match '(qtbase|qtdeclarative|qtsvg|qtimageformats|qtshadertools)' -and $_.Extension -in @('.spdx','.json','.xml','.tag') })
    if ($sboms.Count -gt 0) {
        $dest = Join-Path $notices 'qt-sbom'
        [void](New-Item -ItemType Directory -Path $dest)
        foreach ($file in $sboms) {
            $rel = $file.FullName.Substring($sbom.Length+1)
            $target = SafePath $dest $rel
            $dir = Split-Path $target -Parent
            if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
            Copy-Item -LiteralPath $file.FullName -Destination $target
        }
    }
}
$gccVersion = (@(& $cxx -dumpfullversion -dumpversion) -join ' ').Trim()
if ($LASTEXITCODE -ne 0) { throw 'Existing compiler version probe failed.' }
$runtimeMatches = [ordered]@{}
foreach ($name in @('libgcc_s_seh-1.dll','libstdc++-6.dll','libwinpthread-1.dll')) {
    $local = Join-Path $compilerBin $name
    $runtimeMatches[$name] = (Test-Path -LiteralPath $local -PathType Leaf) -and ((Hash $local) -eq (Hash (Join-Path $stage $name)))
}
$aux = [ordered]@{}
foreach ($name in @('D3Dcompiler_47.dll','opengl32sw.dll')) {
    $file = Join-Path $stage $name
    $kit = Join-Path (Join-Path $qt 'bin') $name
    $sys = Join-Path "$env:SystemRoot\System32" $name
    $aux[$name] = [ordered]@{version=[string](Get-Item -LiteralPath $file).VersionInfo.FileVersion;sha256=(Hash $file);matches_qt_bin=((Test-Path -LiteralPath $kit -PathType Leaf) -and ((Hash $kit) -eq (Hash $file)));matches_system32=((Test-Path -LiteralPath $sys -PathType Leaf) -and ((Hash $sys) -eq (Hash $file)))}
}
$inventory = [ordered]@{source=$source;qt_version=$qtVersion;compiler_version=$gccVersion;compiler_runtime_matches=$runtimeMatches;qt_sbom_files=@($sboms | ForEach-Object { $_.FullName.Substring($sbom.Length+1).Replace('\','/') });auxiliary=$aux;retained_pe_count=$pes.Count;excluded_imports=0;unresolved_imports=@($unresolved | Sort-Object -Unique);notice_status='REVIEW_REQUIRED'}
$inventory | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $notices 'RUNTIME_INVENTORY.json') -Encoding UTF8
$payload = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName | ForEach-Object { [ordered]@{path=$_.FullName.Substring($stage.Length+1).Replace('\','/');sha256=(Hash $_.FullName);bytes=$_.Length} })
$dist = [ordered]@{source=$source;original_manifest_sha256=$originalManifestHash;staged_executable_sha256=$exeHash;notice_revision=$NoticeRevision;excluded=@($exclude.path);files=$payload}
$distPath = Join-Path $stage 'DISTRIBUTION_HASHES.json'
$dist | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $distPath -Encoding UTF8
$distHash = Hash $distPath
Assert-Inventory $stage $dist 'DISTRIBUTION_HASHES.json'
Copy-Item -LiteralPath $stage -Destination $test -Recurse
Assert-Inventory $test $dist 'DISTRIBUTION_HASHES.json'
$oldPath = $env:Path
$envNames = @('QT_SCALE_FACTOR','QT_SCREEN_SCALE_FACTORS','QT_ENABLE_HIGHDPI_SCALING','QT_SCALE_FACTOR_ROUNDING_POLICY','QT_QPA_PLATFORM','QT_PLUGIN_PATH','QML_IMPORT_PATH','QML2_IMPORT_PATH','QT_QPA_PLATFORM_PLUGIN_PATH','QT_QUICK_BACKEND')
$saved = @{}
foreach ($name in $envNames) { $saved[$name]=[Environment]::GetEnvironmentVariable($name,'Process'); [Environment]::SetEnvironmentVariable($name,$null,'Process') }
try {
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem"
    # Startup using ordinary rendering/scaling, then unchanged packaged
    # suite in the already-proven fixed-pixel verification environment.
    $startup = Start-Process -FilePath (Join-Path $test 'RentalStudioP2Review.exe') -ArgumentList '--startup-fit-smoke' -WorkingDirectory $test -Wait -PassThru -RedirectStandardOutput (Join-Path $work 'startup.stdout.log') -RedirectStandardError (Join-Path $work 'startup.stderr.log')
    if ($startup.ExitCode -ne 0) { throw "Ordinary startup failed: $($startup.ExitCode)." }
    $env:QT_ENABLE_HIGHDPI_SCALING = '0'
    $env:QT_QUICK_BACKEND = 'software'
    & (Join-Path $test 'Check-Rental-Studio.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'Derivative packaged checks failed; preserve evidence.' }
    $reports = @(Get-ChildItem -LiteralPath $test -Directory -Filter 'functional-check-evidence-*')
    if ($reports.Count -ne 1) { throw 'Expected one report.' }
    $lines = @(Get-Content -LiteralPath (Join-Path $reports[0].FullName 'RESULTS.txt') | ForEach-Object { [string]$_ })
    if (@($lines | Where-Object { $_ -match '^.+: PASS$' }).Count -ne 8 -or $lines -notcontains 'FINAL: PASS - all eight checks exited 0') { throw 'Incomplete derivative verification.' }
    Assert-Inventory $stage $dist 'DISTRIBUTION_HASHES.json'
    Assert-Inventory $original $m 'RELEASE_CANDIDATE_HASHES.json'
    if ((Hash $distPath) -ne $distHash -or (Hash $originalManifest) -ne $originalManifestHash) { throw 'Manifest changed.' }
    $receipt = [ordered]@{source=$source;executable_sha256=$exeHash;original_manifest_sha256=$originalManifestHash;distribution_manifest_sha256=$distHash;distribution_files=$payload.Count;excluded_files=@($exclude.path);ordinary_startup='PASS';functional_checks_passed=8;result='PASS_DISTRIBUTION_LOCAL';runtime_inventory=$inventory;clean_windows_certified=$false;offline_certified=$false;publication_authorized=$false;distribution_folder=(Split-Path $work -Leaf)}
    $receipt | ConvertTo-Json -Depth 9 | Set-Content -LiteralPath (Join-Path $work 'SUMMARY.json') -Encoding UTF8
    $json = $receipt | ConvertTo-Json -Depth 9 -Compress
    $json | Set-Clipboard
    Write-Host 'Distribution verification receipt copied to clipboard. Publication remains gated.' -ForegroundColor Green
} finally {
    $env:Path=$oldPath
    foreach ($name in $envNames) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
}
