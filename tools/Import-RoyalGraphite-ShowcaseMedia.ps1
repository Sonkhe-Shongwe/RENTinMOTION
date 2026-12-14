# Import only the five verified final media files and prepared showcase documents.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$ToolRepo,
      [Parameter(Mandatory=$true)][string]$Archive,
      [Parameter(Mandatory=$true)][ValidatePattern('^[a-f0-9]{40}$')][string]$Revision)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath $ToolRepo).Path
$archivePath = (Resolve-Path -LiteralPath $Archive).Path
function Hash([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant() }
function Git([string[]]$a) {
    $out = & git -C $repo @a
    if ($LASTEXITCODE -ne 0) { throw "Git failed: $($a -join ' ')" }
    $out
}
if ((Hash $archivePath) -ne 'edd32e691319a6dab77c875c8791e0461f6287cd8ae6b3b4bbc4b973cd2d6a08') { throw 'Media archive SHA-256 mismatch.' }
$remote = ((Git @('remote','get-url','origin')) -join ' ').Trim()
if ($remote -notmatch '^(https://github\.com/|git@github\.com:)Sonkhe-Shongwe/RentalStudio-Development(\.git)?/?$') { throw 'Development remote identity mismatch.' }
Git @('fetch','origin','main') | Out-Host
$head = ((Git @('rev-parse','origin/main')) -join ' ').Trim()
if ($head -ne $Revision) { throw 'Main advanced; do not overwrite newer work.' }
$work = Join-Path (Split-Path $repo -Parent) ('Showcase-Import-' + [guid]::NewGuid().ToString('N').Substring(0,8))
Git @('worktree','add','--detach',$work,$Revision) | Out-Host
$dest = Join-Path $work 'docs\showcase\media'
if (Test-Path -LiteralPath $dest) { throw 'Media directory already exists.' }
[void](New-Item -ItemType Directory -Path $dest)
Expand-Archive -LiteralPath $archivePath -DestinationPath $dest
$expected = [ordered]@{
    'overview.png' = 'd5033f085ca85b95160bc18f6566ba7b8c71969b3dc2b45ae625625d30121601'
    'vehicles.png' = '575182541df331c4f889ce72013843c0cd9222b342911a49fb652242141b421d'
    'rentals.png' = '5aeff874f9358ccb34609daa79e2e50b1e24c46a843294261ae34f6853a4219f'
    'reports.png' = '42f355b81be7c3455af9e4ea4e7b0a86d703c0210e8ddefd4d765e8d2369642c'
    'walkthrough.mp4' = '44f40bea6d69ee514f3a3643a82cb3a9b3e66b731c1f9631d575c50b8eff7346'
}
$actual = @(Get-ChildItem -LiteralPath $dest -Recurse -File)
if ($actual.Count -ne $expected.Count) { throw 'Media inventory differs.' }
foreach ($name in $expected.Keys) {
    if ((Hash (Join-Path $dest $name)) -ne $expected[$name]) { throw "Media digest differs: $name" }
}
$docs = Join-Path $work 'docs\showcase'
foreach ($name in @('README.md','RELEASE_NOTES.md')) {
    Copy-Item -LiteralPath (Join-Path $docs ($name + '.in')) -Destination (Join-Path $docs $name)
}
& git -C $work add -- docs/showcase/media docs/showcase/README.md docs/showcase/RELEASE_NOTES.md
if ($LASTEXITCODE -ne 0) { throw 'Git staging failed.' }
$changed = @(& git -C $work diff --cached --name-only)
if ($LASTEXITCODE -ne 0 -or $changed.Count -ne 7) { throw 'Unexpected staged inventory.' }
$allowed = @('docs/showcase/README.md','docs/showcase/RELEASE_NOTES.md') + @($expected.Keys | ForEach-Object {"docs/showcase/media/$_"})
if (@($changed | Where-Object { $_ -notin $allowed }).Count -ne 0) { throw 'Unexpected staged path.' }
& git -C $work commit -m 'Archive final approved native showcase media and documents'
if ($LASTEXITCODE -ne 0) { throw 'Commit failed; worktree retained.' }
$commit = (& git -C $work rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Commit identity unavailable.' }
& git -C $work push origin HEAD:refs/heads/main
if ($LASTEXITCODE -ne 0) { throw 'Push failed; worktree retained, no retry.' }
$receipt = [ordered]@{result='SHOWCASE_MEDIA_IMPORTED';commit=$commit;parent=$Revision;media_files=5;documents=2;archive_sha256='edd32e691319a6dab77c875c8791e0461f6287cd8ae6b3b4bbc4b973cd2d6a08';showcase_repository_changed=$false;binary_published=$false}
$receipt | ConvertTo-Json -Compress | Set-Clipboard
Write-Host 'Development media archived. Receipt copied to clipboard.' -ForegroundColor Green
