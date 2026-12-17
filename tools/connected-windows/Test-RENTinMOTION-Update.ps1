[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$InitialFeed,
    [Parameter(Mandatory)][string]$UpdateFeed,
    [Parameter(Mandatory)][string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$qa = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $qa) { throw 'Choose a new verification output directory.' }
[void][IO.Directory]::CreateDirectory($qa)
$root = Join-Path $qa 'installation'
$manager = Join-Path $PSScriptRoot 'Manage-RENTinMOTION.ps1'
$initial = Get-Content -LiteralPath (Join-Path $InitialFeed 'channel.json') -Raw | ConvertFrom-Json
$next = Get-Content -LiteralPath (Join-Path $UpdateFeed 'channel.json') -Raw | ConvertFrom-Json
$temporaryBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$fixture = Join-Path $temporaryBase ("rental-studio-e2-native-" + [guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($fixture)
[IO.File]::WriteAllText((Join-Path $fixture 'e2-native.marker'), "E2 NATIVE FICTIONAL TEST ONLY" + [char]10)

function Assert-State([string]$Version) {
    $state = Get-Content -LiteralPath (Join-Path $root 'current.json') -Raw | ConvertFrom-Json
    if ($state.active -ne $Version) { throw "Expected active version $Version, got $($state.active)." }
    return (Join-Path $root "versions\$Version\RENTinMOTION.exe")
}

function Invoke-Native([string]$App, [string[]]$Arguments, [string]$Label) {
    $stdout = Join-Path $qa ($Label + '.stdout.log')
    $stderr = Join-Path $qa ($Label + '.stderr.log')
    $options = [Diagnostics.ProcessStartInfo]::new($App, ($Arguments -join ' '))
    $options.WorkingDirectory = $fixture
    $options.UseShellExecute = $false
    $options.CreateNoWindow = $true
    $options.RedirectStandardOutput = $true
    $options.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($options)
    try {
        $out = $process.StandardOutput.ReadToEndAsync()
        $err = $process.StandardError.ReadToEndAsync()
        $completed = $process.WaitForExit(60000)
        if (!$completed) { $process.Kill(); $process.WaitForExit() }
        [IO.File]::WriteAllText($stdout, $out.GetAwaiter().GetResult())
        [IO.File]::WriteAllText($stderr, $err.GetAwaiter().GetResult())
        if (!$completed) { throw "$Label timed out. Read $stderr." }
        if ($process.ExitCode -ne 0) { throw "$Label failed with exit $($process.ExitCode). Read $stderr." }
        return $out.GetAwaiter().GetResult()
    } finally { $process.Dispose() }
}

function Assert-BinaryVersion([string]$App, [string]$Version) {
    $line = Invoke-Native $App @('--version') "version-$Version"
    if ("$line".Trim() -notmatch ('\s' + [regex]::Escape($Version) + '$')) { throw "The installed application must report $Version." }
}

$priorPlatform = $env:QT_QPA_PLATFORM
$priorBackend = $env:QT_QUICK_BACKEND
$priorLog = $env:QT_FORCE_STDERR_LOGGING
$env:QT_QPA_PLATFORM = 'windows'
$env:QT_QUICK_BACKEND = 'software'
$env:QT_FORCE_STDERR_LOGGING = '1'
try {
    & $manager -Action Install -Feed $InitialFeed -InstallRoot $root -NoShortcuts
    $oldApp = Assert-State $initial.version
    Assert-BinaryVersion $oldApp $initial.version
    $null = Invoke-Native $oldApp @('--self-test') 'initial-offline'
    $null = Invoke-Native $oldApp @('--persistent-sqlite-demo','--e2-native-child-seed') 'initial-sqlite-seed'
    $database = Get-ChildItem -LiteralPath $fixture -Recurse -File -Filter 'fictional.sqlite' | Select-Object -First 1
    if (!$database) { throw 'The installed application did not seed an isolated SQLite workspace.' }
    $before = (Get-FileHash -LiteralPath $database.FullName -Algorithm SHA256).Hash

    $check = & $manager -Action Check -Feed $UpdateFeed -InstallRoot $root
    if (!$check.UpdateAvailable -or $check.Available -ne $next.version) { throw 'Update detection did not report the newer release.' }

    $corrupt = Join-Path $qa 'corrupt-feed'
    [void][IO.Directory]::CreateDirectory($corrupt)
    Copy-Item -LiteralPath (Join-Path $UpdateFeed 'channel.json') -Destination $corrupt
    [IO.File]::WriteAllText((Join-Path $corrupt $next.archive), 'intentionally invalid verification fixture')
    $rejected = $false
    try { & $manager -Action Update -Feed $corrupt -InstallRoot $root }
    catch {
        if ($_.Exception.Message -notlike 'Integrity check failed:*') { throw }
        $rejected = $true
    }
    if (!$rejected) { throw 'Corrupt update was not rejected.' }
    $null = Assert-State $initial.version
    if ((Get-FileHash -LiteralPath $database.FullName).Hash -ne $before) { throw 'Failed update changed the SQLite data.' }

    & $manager -Action Update -Feed $UpdateFeed -InstallRoot $root
    $newApp = Assert-State $next.version
    Assert-BinaryVersion $newApp $next.version
    if ((Get-FileHash -LiteralPath $database.FullName).Hash -ne $before) { throw 'Installation changed the SQLite data.' }
    $null = Invoke-Native $newApp @('--self-test') 'updated-offline'
    $null = Invoke-Native $newApp @('--persistent-sqlite-demo','--e2-native-child-finish') 'updated-sqlite-finish'
    $afterWrite = (Get-FileHash -LiteralPath $database.FullName).Hash
    if ($afterWrite -eq $before) { throw 'The updated application did not persist the expected SQLite writes.' }

    & $manager -Action Rollback -InstallRoot $root
    $rolledBack = Assert-State $initial.version
    if ((Get-FileHash -LiteralPath $database.FullName).Hash -ne $afterWrite) { throw 'Rollback changed the SQLite data.' }
    $null = Invoke-Native $rolledBack @('--persistent-sqlite-demo','--e2-native-child-verify') 'rollback-sqlite-verify'
    "PASS: installed $($initial.version), detected and applied $($next.version), rejected corrupt bytes, and reopened SQLite after rollback."
} finally {
    $env:QT_QPA_PLATFORM = $priorPlatform
    $env:QT_QUICK_BACKEND = $priorBackend
    $env:QT_FORCE_STDERR_LOGGING = $priorLog
    $verifiedFixture = (Resolve-Path -LiteralPath $fixture).Path
    if ([IO.Path]::GetDirectoryName($verifiedFixture) -ne $temporaryBase -or
        ![IO.Path]::GetFileName($verifiedFixture).StartsWith('rental-studio-e2-native-')) { throw 'Unexpected temporary fixture path.' }
    Remove-Item -LiteralPath $verifiedFixture -Recurse -Force
}
