[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Application,
    [Parameter(Mandatory)][string]$Version,
    [Parameter(Mandatory)][string]$Feed,
    [Parameter(Mandatory)][string]$QtBin
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$OfflineSchema = 3
if ($Version -notmatch '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') { throw 'Use major.minor.patch.' }
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$binary = (Resolve-Path -LiteralPath $Application).Path
$feedPath = [IO.Path]::GetFullPath($Feed).TrimEnd('\')
[void][IO.Directory]::CreateDirectory($feedPath)
$archiveName = "RENTinMOTION-$Version.zip"
$archive = Join-Path $feedPath $archiveName
if (Test-Path -LiteralPath $archive) { throw "Release $Version already exists. Build a new version or choose a new feed." }
$stage = Join-Path $feedPath ("stage-" + [guid]::NewGuid())
$temporaryArchive = Join-Path $feedPath ("archive-" + [guid]::NewGuid() + ".zip")
$priorLogging = $env:QT_FORCE_STDERR_LOGGING
[void][IO.Directory]::CreateDirectory($stage)
try {
    $app = Join-Path $stage 'RENTinMOTION.exe'
    Copy-Item -LiteralPath $binary -Destination $app
    $deployment = @('--release', '--verbose', '0', '--no-translations', '--include-plugins', 'qschannelbackend',
        '--qmldir', (Join-Path $repo 'spikes\qtquick_p2'), $app)
    & (Join-Path $QtBin 'windeployqt.exe') @deployment
    if ($LASTEXITCODE -ne 0) { throw "Qt deployment failed with exit code $LASTEXITCODE." }
    $env:QT_FORCE_STDERR_LOGGING = '1'
    $reportedVersion = & $app --version
    if ($LASTEXITCODE -ne 0 -or "$reportedVersion" -notmatch ('\s' + [regex]::Escape($Version) + '$')) {
        throw "The binary must report desktop version $Version."
    }
    $demo = Join-Path $stage 'demo'
    [void][IO.Directory]::CreateDirectory($demo)
    foreach ($fixture in @('vehicles.txt','rentals.txt')) {
        Copy-Item -LiteralPath (Join-Path $repo "demo\$fixture") -Destination $demo
    }
    Copy-Item -LiteralPath (Join-Path $repo 'LICENSE'),(Join-Path $repo 'THIRD_PARTY_NOTICES.md') -Destination $stage
    $files = @(Get-ChildItem -LiteralPath $stage -File -Recurse -Force | Sort-Object FullName | ForEach-Object {
        @{ path=$_.FullName.Substring($stage.Length + 1).Replace('\', '/'); sha256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    })
    $utf8 = [Text.UTF8Encoding]::new($false)
    [IO.File]::WriteAllText((Join-Path $stage 'payload.json'), (@{ schema=1; offlineSchema=$OfflineSchema; version=$Version; files=$files } | ConvertTo-Json -Depth 4 -Compress), $utf8)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $temporaryArchive, [IO.Compression.CompressionLevel]::Fastest, $false)
    $hash = (Get-FileHash -LiteralPath $temporaryArchive -Algorithm SHA256).Hash
    [IO.File]::Move($temporaryArchive, $archive)
    foreach ($script in @('Install-RENTinMOTION.cmd','Manage-RENTinMOTION.ps1')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $script) -Destination $feedPath
    }
    $channel = Join-Path $feedPath 'channel.json'
    $pointer = Join-Path $feedPath ("channel-" + [guid]::NewGuid() + ".tmp")
    [IO.File]::WriteAllText($pointer, (@{ schema=1; offlineSchema=$OfflineSchema; version=$Version; archive=$archiveName; sha256=$hash } | ConvertTo-Json -Compress), $utf8)
    if ([IO.File]::Exists($channel)) { [IO.File]::Replace($pointer, $channel, [NullString]::Value) }
    else { [IO.File]::Move($pointer, $channel) }
    [pscustomobject]@{ Version=$Version; Archive=$archive; SHA256=$hash }
} finally {
    $env:QT_FORCE_STDERR_LOGGING = $priorLogging
    $resolvedStage = (Resolve-Path -LiteralPath $stage).Path
    if (!$resolvedStage.StartsWith($feedPath + '\stage-', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Release staging path is outside the expected feed.'
    }
    Remove-Item -LiteralPath $resolvedStage -Recurse -Force
    if (Test-Path -LiteralPath $temporaryArchive) { Remove-Item -LiteralPath $temporaryArchive }
}
