[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Application,
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$ApplicationSource,
    [Parameter(Mandatory)][string]$VerifiedRuntimeInstaller,
    [Parameter(Mandatory)][string]$Wix,
    [Parameter(Mandatory)][string]$Objdump,
    [Parameter(Mandatory)][string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath $Application).Path
$archive = (Resolve-Path -LiteralPath $VerifiedRuntimeInstaller).Path
$wixExe = (Resolve-Path -LiteralPath $Wix).Path
$objdumpExe = (Resolve-Path -LiteralPath $Objdump).Path
$output = [IO.Path]::GetFullPath($OutputDirectory)
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$icon = Join-Path $repo 'spikes/qtquick_p2/assets/brand/RENTinMOTION-dark.ico'
$uiExtension = Join-Path (Split-Path -LiteralPath $wixExe) '.wix/extensions/WixToolset.UI.wixext/5.0.2/wixext5/WixToolset.UI.wixext.dll'

if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne '63525289af3138db9c86939759899909b807682a0e8a5c6d88b3fe78e3245bf3') {
    throw 'Use the verified 2.0.4 public Windows ZIP as the Qt 6.10.2 runtime source.'
}
$compilerVersion = & $wixExe --version
if ($LASTEXITCODE -ne 0 -or "$compilerVersion" -notmatch '^5\.0\.2(?:\+|$)' -or !(Test-Path -LiteralPath $uiExtension)) {
    throw 'WiX 5.0.2 and the local WixToolset.UI.wixext 5.0.2 extension are required.'
}
if (Test-Path -LiteralPath $output) { throw 'Choose a new output directory.' }

[void][IO.Directory]::CreateDirectory($output)
$payload = Join-Path $output 'payload'
[void][IO.Directory]::CreateDirectory($payload)
$inner = Join-Path $output 'verified-runtime.zip'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry('RENTinMOTION-2.0.4.zip'), $inner, $false)
} finally { $zip.Dispose() }

$zip = [IO.Compression.ZipFile]::OpenRead($inner)
try {
    foreach ($entry in $zip.Entries) {
        if (!$entry.Name -or $entry.FullName -in @('payload.json', 'THIRD_PARTY_NOTICES.md', 'RENTinMOTION.exe', 'notices/RUNTIME_PROVENANCE.json')) { continue }
        $target = [IO.Path]::GetFullPath((Join-Path $payload $entry.FullName))
        if (!$target.StartsWith($payload + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'The runtime archive contains an invalid destination.'
        }
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $false)
    }
} finally { $zip.Dispose() }

$exe = Join-Path $payload 'RENTinMOTION.exe'
Copy-Item -LiteralPath $source -Destination $exe
$imports = & $objdumpExe -p $exe
if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the application imports.' }
foreach ($line in $imports) {
    if ($line -match 'DLL Name:\s*(\S+)') {
        $name = $Matches[1]
        if (!(Test-Path -LiteralPath (Join-Path $payload $name)) -and
            !(Test-Path -LiteralPath (Join-Path "$env:SystemRoot/System32" $name)) -and
            $name -notmatch '^(api-ms-|ext-ms-)') {
            throw "The new executable requires a runtime file that is absent: $name"
        }
    }
}
if ((@(& $exe --version) -join '').Trim() -ne "RENTinMOTION $Version" -or $LASTEXITCODE -ne 0) {
    throw 'The executable version must match the requested MSI version.'
}

$notice = @"
# RENTinMOTION $Version | Distribution notices

The MIT licence covers the original RENTinMOTION application code. The application source is available at https://github.com/Sonkhe-Shongwe/RENTinMOTION/tree/$ApplicationSource.

This installer reuses the unchanged Qt 6.10.2 and MinGW-w64 runtime binaries from the verified Windows 2.0.4 release. The original notices, image attributions and bills of materials are in the notices folder. The matching runtime source archives and build instructions are available at no charge at https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4. These source archives correspond to the runtime files in this installer.

Qt is dynamically linked. You may replace the LGPL shared libraries with compatible modified builds and reverse engineer the application to debug those changes. Work from a separately extracted, writable copy of the program files. For an administrative extraction, use Windows Installer to extract the MSI to an empty folder, then replace the relevant libraries and start RENTinMOTION.exe from that copy. Local Workspace uses the existing data profile of the current Windows user.

The setup uses WiX 5.0.2. The WiX licence is included in notices/WIX-5.0.2-LICENSE.txt. The corresponding WiX source is at https://github.com/wixtoolset/wix/tree/v5.0.2.

The application and installer are unsigned. The installer checksum verifies file integrity. Qt 6.10.2 is covered by the security advisories at https://www.qt.io/security-advisories.
"@
Set-Content -LiteralPath (Join-Path $payload 'THIRD_PARTY_NOTICES.md') -Value $notice -Encoding UTF8
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'WIX-5.0.2-LICENSE.txt') -Destination (Join-Path $payload 'notices')

$artwork = Join-Path $output 'artwork'
& (Join-Path $PSScriptRoot 'New-InstallerArtwork.ps1') -IconPath $icon -OutputDirectory $artwork
$installer = Join-Path $output "RENTinMOTION-$Version-Windows-x64.msi"
$wixArgs = @(
    'build', (Join-Path $PSScriptRoot 'Installer.wxs'), '-arch', 'x64', '-ext', $uiExtension, '-out', $installer,
    '-d', "ProductVersion=$Version", '-d', "PayloadDirectory=$payload", '-d', "BrandIcon=$icon",
    '-d', "WizardAssets=$artwork", '-d', "InstallerTerms=$(Join-Path $PSScriptRoot 'InstallerTerms.rtf')"
)
& $wixExe @wixArgs
if ($LASTEXITCODE -ne 0) { throw 'MSI compilation or validation failed.' }

$digest = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath (Join-Path $output 'SHA256SUMS.txt') -Value "$digest  $([IO.Path]::GetFileName($installer))" -Encoding ASCII
[pscustomobject]@{ Version = $Version; Installer = $installer; SHA256 = $digest }
