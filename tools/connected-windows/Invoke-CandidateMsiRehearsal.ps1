[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'This machine-wide rehearsal requires a disposable GitHub-hosted Windows runner.'
}
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$output = Join-Path $env:RUNNER_TEMP ('rim-msi-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $output
$qtHome = Split-Path (Split-Path $env:QT_ROOT_DIR)
$compiler = Join-Path $qtHome 'Tools/mingw1310_64/bin'
if (!(Test-Path (Join-Path $compiler 'g++.exe'))) { throw 'The matching Qt MinGW 13.1 toolchain is missing.' }
$env:Path = "$compiler;" + $env:Path
$build = Join-Path $output 'build'
cmake -S $root -B $build -G Ninja -DCMAKE_BUILD_TYPE=Release "-DCMAKE_PREFIX_PATH=$env:QT_ROOT_DIR" -DCMAKE_CXX_COMPILER=g++ -DBUILD_QTQUICK_P2_SPIKE=ON -DBUILD_P7_SQLITE_SANDBOX=ON -DBUILD_TESTING=ON
cmake --build $build --target rental_studio_qtquick_spike --parallel 3

$runtime = Join-Path $output 'RENTinMOTION-2.0.4-Windows-x64.zip'
Invoke-WebRequest 'https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip' -OutFile $runtime
$toolPath = Join-Path $output 'wix'
dotnet tool install wix --version 5.0.2 --tool-path $toolPath
$wix = Join-Path $toolPath 'wix.exe'
Push-Location $toolPath
try { & $wix extension add WixToolset.UI.wixext/5.0.2 } finally { Pop-Location }
$candidateDirectory = Join-Path $output 'candidate'
$candidate = & (Join-Path $PSScriptRoot 'New-RENTinMOTION-Msi.ps1') -Application (Join-Path $build 'spikes/qtquick_p2/rental_studio_qtquick_spike.exe') `
    -Version '2.1.0' -ApplicationSource $env:GITHUB_SHA -VerifiedRuntimeInstaller $runtime -Wix $wix `
    -Objdump (Join-Path $compiler 'objdump.exe') -OutputDirectory $candidateDirectory
$candidate = @($candidate)[-1]
$payload = Join-Path $candidateDirectory 'payload'
$fixture = Join-Path $output 'upgrade-test-2.0.99.msi'
$ui = Join-Path $toolPath '.wix/extensions/WixToolset.UI.wixext/5.0.2/wixext5/WixToolset.UI.wixext.dll'
& $wix build (Join-Path $PSScriptRoot 'Installer.wxs') -arch x64 -ext $ui -out $fixture `
    -d ProductVersion=2.0.99 -d "PayloadDirectory=$payload" `
    -d "BrandIcon=$(Join-Path $root 'spikes/qtquick_p2/assets/brand/RENTinMOTION-dark.ico')" `
    -d "WizardAssets=$(Join-Path $candidateDirectory 'artwork')" -d "InstallerTerms=$(Join-Path $PSScriptRoot 'InstallerTerms.rtf')"

# The packaged executable seeds an actual local SQLite profile on the clean VM.
# The lower-version MSI is an upgrade fixture built with the same payload.
$profile = Join-Path $env:LOCALAPPDATA 'RentalStudioP2Spike'
if (Test-Path -LiteralPath $profile) { throw 'Use an empty runner profile.' }
$launch = [System.Diagnostics.ProcessStartInfo]::new((Join-Path $payload 'RENTinMOTION.exe'))
$launch.UseShellExecute = $false
$launch.WorkingDirectory = $payload
$launch.ArgumentList.Add('--local')
foreach ($variable in @('QT_PLUGIN_PATH', 'QML_IMPORT_PATH', 'QML2_IMPORT_PATH')) {
    $null = $launch.Environment.Remove($variable)
}
$launch.Environment['PATH'] = (($env:Path -split ';') |
    Where-Object { $_ -and !$_.StartsWith($qtHome, [StringComparison]::OrdinalIgnoreCase) }) -join ';'
$process = [Diagnostics.Process]::Start($launch)
try {
    $db = $null
    for ($attempt = 0; $attempt -lt 60 -and !$db; $attempt++) {
        if ($process.HasExited) { throw 'The packaged app exited before creating a profile.' }
        Start-Sleep -Seconds 1
        $db = Get-ChildItem -LiteralPath $profile -Filter 'fictional.sqlite' -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        $process.Refresh()
        if (!$process.MainWindowHandle) { $db = $null }
    }
    if (!$db) { throw 'No SQLite profile was created by the packaged app.' }
    if (!$process.CloseMainWindow() -or !$process.WaitForExit(15000)) { throw 'Local Workspace did not close cleanly.' }
} finally {
    if (!$process.HasExited) { Stop-Process -Id $process.Id }
}
python -c "import sqlite3, sys; db=sqlite3.connect(sys.argv[1]); assert db.execute('pragma integrity_check').fetchone()==('ok',); assert not db.execute('pragma foreign_key_check').fetchall(); assert db.execute('select count(*) from vehicles').fetchone()[0]>0" $db.FullName
$logs = Join-Path $output 'lifecycle'
try {
    & (Join-Path $PSScriptRoot 'Test-RENTinMOTION-Msi.ps1') -Installer $candidate.Installer -UpgradeFixture $fixture `
        -OutputDirectory $logs -WorkspaceProfile $profile
    Write-Output "Source $env:GITHUB_SHA. Private MSI SHA-256 $($candidate.SHA256)."
} finally {
    if (Test-Path (Join-Path $logs 'result.txt')) { Get-Content (Join-Path $logs 'result.txt') }
    if (Test-Path $logs) {
        Get-ChildItem -LiteralPath $logs -Filter '*.log' -File | ForEach-Object {
            $_.Name
            Select-String -LiteralPath $_.FullName -Pattern 'MainEngineThread is returning|Return value 3' | Select-Object -Last 3
        }
    }
}
