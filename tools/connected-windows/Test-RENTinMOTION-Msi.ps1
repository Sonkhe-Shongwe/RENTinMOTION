[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$UpgradeFixture,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$WorkspaceProfile
)

$ErrorActionPreference = 'Stop'
$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this test from an elevated Windows PowerShell session.'
}
$candidate = (Resolve-Path -LiteralPath $Installer).Path
$fixture = (Resolve-Path -LiteralPath $UpgradeFixture).Path
$profile = (Resolve-Path -LiteralPath $WorkspaceProfile).Path
$logs = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$application = Join-Path $env:ProgramFiles 'RENTinMOTION'
$startMenu = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'RENTinMOTION'
$desktop = Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'RENTinMOTION.lnk'
$uninstallKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'

function Get-Registration {
    Get-ItemProperty $uninstallKey | Where-Object DisplayName -EQ 'RENTinMOTION'
}
if ((Test-Path -LiteralPath $application) -or (Test-Path -LiteralPath $startMenu) -or
    (Test-Path -LiteralPath $desktop) -or (Get-Registration)) {
    throw 'The machine-wide RENTinMOTION location is already in use. Test on a clean machine.'
}

function Invoke-Installer([string]$Verb, [string]$Package, [string]$Name, [string]$Options = '', [int]$Expected = 0) {
    $log = Join-Path $logs "$Name.log"
    $arguments = '{0} "{1}" /qn REBOOT=ReallySuppress {2} /l*v "{3}"' -f $Verb, $Package, $Options, $log
    $process = Start-Process "$env:SystemRoot\System32\msiexec.exe" -ArgumentList $arguments -Wait -PassThru -WindowStyle Hidden
    if ($process.ExitCode -ne $Expected) {
        throw "$Name returned $($process.ExitCode), expected $Expected. See $log."
    }
}

function Get-ProfileSnapshot {
    Get-ChildItem -LiteralPath $profile -Recurse -File -Force | Sort-Object FullName | ForEach-Object {
        '{0} {1}' -f $_.FullName, (Get-FileHash -LiteralPath $_.FullName).Hash
    }
}

function Assert-Installation([string]$Version, [bool]$HasDesktop) {
    $registration = @(Get-Registration)
    $target = Join-Path $application 'RENTinMOTION.exe'
    if ($registration.Count -ne 1 -or $registration[0].DisplayVersion -ne $Version -or !(Test-Path -LiteralPath $target)) {
        throw "Expected exactly one Installed Apps entry and program files for $Version."
    }
    $shortcuts = [ordered]@{'RENTinMOTION' = '--connected'; 'RENTinMOTION - Local Workspace' = '--local'}
    if ($Version -eq '2.1.0' -and @(Get-ChildItem -LiteralPath $startMenu -Filter '*.lnk' -File).Count -ne $shortcuts.Count) {
        throw 'The Start menu should contain exactly two workspace shortcuts.'
    }
    $shell = New-Object -ComObject WScript.Shell
    foreach ($shortcut in $shortcuts.GetEnumerator()) {
        $path = Join-Path $startMenu ($shortcut.Key + '.lnk')
        if (!(Test-Path -LiteralPath $path)) { throw "Missing shortcut $path" }
        $link = $shell.CreateShortcut($path)
        if ($link.TargetPath -ne $target -or $link.Arguments -ne $shortcut.Value) {
            throw "Unexpected target or arguments for $path."
        }
    }
    if ((Test-Path -LiteralPath $desktop) -ne $HasDesktop) { throw 'Unexpected desktop shortcut state.' }
    if ($HasDesktop) {
        $link = $shell.CreateShortcut($desktop)
        if ($link.TargetPath -ne $target -or $link.Arguments -ne '') { throw 'Desktop shortcut does not use the default Connected launch.' }
    }
}

function Assert-Uninstalled {
    if ((Test-Path -LiteralPath $application) -or (Test-Path -LiteralPath $startMenu) -or
        (Test-Path -LiteralPath $desktop) -or (Get-Registration)) {
        throw 'Installation files, shortcuts or registration remained after uninstall.'
    }
}

$originalProfile = @(Get-ProfileSnapshot)
if ($originalProfile.Count -eq 0) { throw 'Provide a non-empty test profile.' }
try {
    Invoke-Installer /i $candidate '01-clean-install'
    Assert-Installation '2.1.0' $false
    $notice = Join-Path $application 'THIRD_PARTY_NOTICES.md'
    Remove-Item -LiteralPath $notice
    Invoke-Installer /fa $candidate '02-repair'
    if (!(Test-Path -LiteralPath $notice)) { throw 'Repair did not restore the removed installed notice.' }
    Invoke-Installer /x $candidate '03-clean-uninstall'
    Assert-Uninstalled

    Invoke-Installer /i $fixture '04-install-older-fixture' 'ADDLOCAL=Workspace,DesktopShortcut'
    Assert-Installation '2.0.99' $true
    Invoke-Installer /i $candidate '05-major-upgrade'
    Assert-Installation '2.1.0' $true
    Invoke-Installer /i $fixture '06-reject-downgrade' -Expected 1603
    if (!(Select-String -LiteralPath (Join-Path $logs '06-reject-downgrade.log') -SimpleMatch 'A newer version of RENTinMOTION is installed.')) {
        throw 'Downgrade failed for an unexpected reason.'
    }
    Assert-Installation '2.1.0' $true
    Invoke-Installer /x $candidate '07-upgraded-uninstall'
    Assert-Uninstalled
    if (Compare-Object $originalProfile @(Get-ProfileSnapshot)) { throw 'The existing Local Workspace profile changed during installer operations.' }
    'PASS: install, repair, upgrade, downgrade rejection, uninstall, shortcut choices and unchanged Local Workspace profile.' |
        Set-Content -LiteralPath (Join-Path $logs 'result.txt')
} catch {
    $_ | Out-String | Set-Content -LiteralPath (Join-Path $logs 'result.txt')
    throw
} finally {
    foreach ($registration in @(Get-Registration)) {
        if ($registration.DisplayVersion -in @('2.0.99', '2.1.0')) {
            Invoke-Installer /x $registration.PSChildName "cleanup-$($registration.DisplayVersion)"
        }
    }
}
