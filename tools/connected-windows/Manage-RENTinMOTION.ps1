[CmdletBinding()]
param(
    [ValidateSet('Install','Check','Update','Rollback','Launch')]
    [string]$Action = 'Check',
    [string]$Feed,
    [string]$InstallRoot = (Join-Path $env:LOCALAPPDATA 'RENTinMOTION\Connected'),
    [ValidateSet('Connected','Offline','SQLite')]
    [string]$Mode = 'Connected',
    [switch]$NoShortcuts
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$OfflineSchema = 3

function Read-Json([string]$Path) {
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Resolve-Local([string]$Path) {
    $resolved = [IO.Path]::GetFullPath($Path)
    if ($resolved.StartsWith('\\')) { throw 'Choose a trusted local folder.' }
    return $resolved.TrimEnd([IO.Path]::DirectorySeparatorChar)
}

function Assert-Child([string]$Parent, [string]$Child) {
    $resolved = Resolve-Local $Child
    if (!$resolved.StartsWith($Parent + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The path is outside its expected folder.'
    }
    return $resolved
}

function Assert-Version([string]$Value) {
    if ($Value -notmatch '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') {
        throw "Invalid desktop version: $Value"
    }
    return [version]::Parse($Value)
}

function Test-Hash([string]$Path, [string]$Expected) {
    if ($Expected -notmatch '^[0-9a-fA-F]{64}$' -or
        (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "Integrity check failed: $([IO.Path]::GetFileName($Path))"
    }
}

function Publish-State($State) {
    $temp = Join-Path $Root ("state-" + [guid]::NewGuid() + ".tmp")
    [IO.File]::WriteAllText($temp, ($State | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false))
    if ([IO.File]::Exists($StatePath)) { [IO.File]::Replace($temp, $StatePath, [NullString]::Value) }
    else { [IO.File]::Move($temp, $StatePath) }
}

function Get-Channel([string]$Folder) {
    $channel = Read-Json (Join-Path $Folder 'channel.json')
    $null = Assert-Version $channel.version
    if ($channel.schema -ne 1 -or $channel.offlineSchema -ne $OfflineSchema -or $channel.archive -cne "RENTinMOTION-$($channel.version).zip") {
        throw 'This folder has an unsupported release manifest.'
    }
    return $channel
}

function Test-Payload([string]$Directory, [string]$Version) {
    $manifest = Read-Json (Join-Path $Directory 'payload.json')
    if ($manifest.schema -ne 1 -or $manifest.offlineSchema -ne $OfflineSchema -or $manifest.version -cne $Version) {
        throw 'Payload version or offline schema differs from its release.'
    }
    $receipt = Join-Path $Directory 'release.sha256'
    $files = @(Get-ChildItem -LiteralPath $Directory -Recurse -Force -File | Where-Object FullName -ne $receipt)
    if ($files.Count -ne @($manifest.files).Count + 1) { throw 'Payload has missing or unexpected files.' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $manifest.files) {
        $file = Assert-Child $Directory (Join-Path $Directory $item.path)
        if (!$seen.Add($file)) { throw 'Payload lists a duplicate file.' }
        Test-Hash $file $item.sha256
    }
    if (!$seen.Contains((Join-Path $Directory 'RENTinMOTION.exe'))) { throw 'Payload is missing the application.' }
}

function Expand-Verified([string]$Archive, [string]$Destination) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        foreach ($entry in $zip.Entries) {
            $relative = $entry.FullName.Replace('/', '\')
            if ([IO.Path]::IsPathRooted($relative) -or $relative.Contains(':')) { throw 'Archive contains an invalid path.' }
            $file = Assert-Child $Destination (Join-Path $Destination $relative)
            if (!$entry.Name) { [void][IO.Directory]::CreateDirectory($file); continue }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $file, $false)
        }
    } finally { $zip.Dispose() }
}

function Install-Version($Channel, [string]$Folder) {
    $version = [string]$Channel.version
    $archive = Join-Path $Folder $Channel.archive
    Test-Hash $archive $Channel.sha256
    $destination = Assert-Child $Versions (Join-Path $Versions $version)
    if (Test-Path -LiteralPath $destination) {
        Test-Payload $destination $version
        if ((Get-Content -LiteralPath (Join-Path $destination 'release.sha256') -Raw).Trim() -ne $Channel.sha256) {
            throw 'This version was already installed from different release bytes.'
        }
        return
    }
    $stage = Assert-Child $Versions (Join-Path $Versions ("stage-" + [guid]::NewGuid()))
    [void][IO.Directory]::CreateDirectory($stage)
    try {
        Expand-Verified $archive $stage
        Test-Payload $stage $version
        [IO.File]::WriteAllText((Join-Path $stage 'release.sha256'), $Channel.sha256)
        [IO.Directory]::Move($stage, $destination)
    } finally {
        if ([IO.Directory]::Exists($stage)) {
            $verifiedStage = Assert-Child $Versions $stage
            Remove-Item -LiteralPath $verifiedStage -Recurse -Force
        }
    }
}

function Test-Installed([string]$Version) {
    $null = Assert-Version $Version
    $folder = Assert-Child $Versions (Join-Path $Versions $Version)
    Test-Payload $folder $Version
}

function Install-Shortcuts {
    $menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'RENTinMOTION Connected'
    [void][IO.Directory]::CreateDirectory($menu)
    $shell = New-Object -ComObject WScript.Shell
    $manager = Join-Path $Root 'Manage-RENTinMOTION.ps1'
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $argsPrefix = '-NoProfile -File "{0}" -InstallRoot "{1}"' -f $manager, $Root
    foreach ($shortcut in @(
        @{ Name='Connected rental desk'; Options='-Action Launch -Mode Connected'; Style=7 },
        @{ Name='Offline workspace'; Options='-Action Launch -Mode Offline'; Style=7 },
        @{ Name='Offline workspace (local storage)'; Options='-Action Launch -Mode SQLite'; Style=7 },
        @{ Name='Check for updates'; Options='-Action Check'; Style=1 },
        @{ Name='Install available update'; Options='-Action Update'; Style=1 },
        @{ Name='Restore previous version'; Options='-Action Rollback'; Style=1 }
    )) {
        $link = $shell.CreateShortcut((Join-Path $menu ($shortcut.Name + '.lnk')))
        $link.TargetPath = $powershell
        $keepOpen = if ($shortcut.Style -eq 1) { '-NoExit ' } else { '' }
        $link.Arguments = "$keepOpen$argsPrefix $($shortcut.Options)"
        $link.WorkingDirectory = $Root
        $link.WindowStyle = $shortcut.Style
        $link.Save()
    }
}

$Root = Resolve-Local $InstallRoot
$Versions = Assert-Child $Root (Join-Path $Root 'versions')
$StatePath = Join-Path $Root 'current.json'
if ($Action -ne 'Install' -and !(Test-Path -LiteralPath $StatePath -PathType Leaf)) { throw 'Install RENTinMOTION first.' }
if ($Action -eq 'Install') { [void][IO.Directory]::CreateDirectory($Versions) }
$lock = [IO.File]::Open((Join-Path $Root 'install.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
try {
    $state = if (Test-Path -LiteralPath $StatePath -PathType Leaf) { Read-Json $StatePath } else { $null }
    if ($state) {
        if ($state.schema -ne 1) { throw 'Unsupported installation state.' }
        $current = Assert-Version $state.active
    }
    switch ($Action) {
        'Install' {
            if ($state) { throw 'RENTinMOTION is installed. Choose Install available update.' }
            $folder = Resolve-Local $(if ($Feed) { $Feed } else { $PSScriptRoot })
            $channel = Get-Channel $folder
            Install-Version $channel $folder
            $manager = Join-Path $Root 'Manage-RENTinMOTION.ps1'
            if ($PSCommandPath -ne $manager) { Copy-Item -LiteralPath $PSCommandPath -Destination $manager }
            if (!$NoShortcuts) { Install-Shortcuts }
            Publish-State @{ schema=1; active=$channel.version; previous=$null; feed=$folder }
            "Installed RENTinMOTION $($channel.version)."
        }
        { $_ -in 'Check','Update' } {
            $folder = Resolve-Local $(if ($Feed) { $Feed } else { $state.feed })
            $channel = Get-Channel $folder
            $next = Assert-Version $channel.version
            if ($Action -eq 'Check') {
                [pscustomobject]@{ Installed=$state.active; Available=$channel.version; UpdateAvailable=($next -gt $current) }
                break
            }
            if ($next -le $current) { "RENTinMOTION $($state.active) is current."; break }
            Install-Version $channel $folder
            Publish-State @{ schema=1; active=$channel.version; previous=$state.active; feed=$folder }
            "Updated RENTinMOTION to $($channel.version). Previous version $($state.active) is available for rollback."
        }
        'Rollback' {
            if (!$state.previous) { throw 'There is no previous installed version.' }
            Test-Installed $state.previous
            Publish-State @{ schema=1; active=$state.previous; previous=$state.active; feed=$state.feed }
            "Restored RENTinMOTION $($state.previous)."
        }
        'Launch' {
            $folder = Assert-Child $Versions (Join-Path $Versions $state.active)
            $executable = Join-Path $folder 'RENTinMOTION.exe'
            $options = switch ($Mode) { Connected { '--connected' } SQLite { '--persistent-sqlite-demo' } }
            if ($options) { Start-Process -FilePath $executable -ArgumentList $options -WorkingDirectory $folder }
            else { Start-Process -FilePath $executable -WorkingDirectory $folder }
        }
    }
} finally { $lock.Dispose() }
