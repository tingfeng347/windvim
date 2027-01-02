<#
.SYNOPSIS
Back up a native WindVim configuration and matching launchers.
.EXAMPLE
pwsh -NoProfile -File ./uninstall.ps1 -Purge
#>
[CmdletBinding()]
param([string]$AppName = 'windvim', [switch]$Purge, [switch]$NoLauncher)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw 'WindVim requires PowerShell 7+. Run pwsh -File ./uninstall.ps1 or install PowerShell via winget install --id Microsoft.PowerShell --exact --source winget.'
}
if (-not $IsWindows) { throw 'Use uninstall.sh on Linux/macOS.' }
. (Join-Path $PSScriptRoot 'scripts/windows.ps1')
$paths = Get-WindVimPaths $AppName
$cmd = Join-Path $paths.Bin 'windvim.cmd'
$script = Join-Path $paths.Bin 'windvim-launch.ps1'
$targets = @($paths.Config)
$dataTargets = @($paths.Data, $paths.State, $paths.Cache) | Select-Object -Unique
if ($Purge) { $targets += $dataTargets }
if (-not $NoLauncher) { $targets += @($cmd, $script) }
# Validate all absolute paths and junctions before changing anything.
foreach ($target in $targets) { Assert-WindVimTarget $target $PSScriptRoot }
$owner = Join-Path $paths.Config '.windvim-owner'
$legacy = Test-WindVimLegacy $paths.Config
$owned = @()
if ((Test-Path -LiteralPath $paths.Config) -and -not $legacy) {
    Assert-WindVimTarget $owner $PSScriptRoot
    $owned = @(Get-Content -LiteralPath $owner -Encoding utf8)
    if ($owned.Count -eq 0 -or $owned[0] -cne $AppName) { throw 'Wrong WindVim owner' }
}
foreach ($target in $dataTargets) {
    if ($target -eq $paths.Config -or -not (Test-Path -LiteralPath $target)) { continue }
    $retained = Join-Path $target '.windvim-retained'
    Assert-WindVimTarget $retained $PSScriptRoot
    if ($legacy -or $target -in $owned) {
        if (-not $Purge -and -not (Test-Path -LiteralPath $retained)) {
            Write-WindVimUtf8 $retained $paths.Config
        }
    } elseif ($Purge -and (-not (Test-Path -LiteralPath $retained -PathType Leaf) -or
        (Get-Content -LiteralPath $retained -Raw -Encoding utf8) -ne $paths.Config)) {
        throw "Refusing unowned data: $target"
    }
}
$stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + ".$PID"
Backup-WindVimPath $paths.Config $stamp
if (-not $NoLauncher -and (Test-Path -LiteralPath $script -PathType Leaf) -and (Test-Path -LiteralPath $cmd -PathType Leaf)) {
    $body = Get-Content -LiteralPath $script -Raw -Encoding utf8
    if (($body -split '\r?\n', 2)[0] -ceq "# WindVim launcher appname=$AppName" -and
        (Get-Content -LiteralPath $cmd -Raw -Encoding utf8) -ceq (Get-WindVimCmdLauncher)) {
        Backup-WindVimPath $cmd $stamp
        Backup-WindVimPath $script $stamp
    } else { Write-Host 'Kept unrelated launchers.' }
}
if ($Purge) {
    foreach ($target in $dataTargets) {
        if (Test-Path -LiteralPath $target) {
            Remove-Item -LiteralPath $target -Recurse -Force
            Write-Host "Removed: $target"
        }
    }
}
Write-Host "Uninstalled WindVim: $AppName (configuration backups retained)"
