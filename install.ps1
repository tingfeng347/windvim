<#
.SYNOPSIS
Install native Windows WindVim, preserving existing Neovim configurations.
.EXAMPLE
pwsh -NoProfile -File ./install.ps1
.EXAMPLE
pwsh -NoProfile -File ./install.ps1 -Force -NoDeps
#>
[CmdletBinding()]
param(
    [string]$AppName = 'windvim',
    [switch]$Force,
    [switch]$NoLauncher,
    [switch]$NoPath,
    [switch]$NoDeps
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host 'WindVim requires PowerShell 7+. Switching to the install.cmd bootstrap.'
    if ($AppName -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]*$') { throw 'Invalid application name.' }
    $forward = @('-AppName', $AppName)
    foreach ($flag in 'Force','NoLauncher','NoPath','NoDeps') {
        if ($PSBoundParameters[$flag]) { $forward += "-$flag" }
    }
    & (Join-Path $PSScriptRoot 'install.cmd') @forward
    exit $LASTEXITCODE
}
if (-not $IsWindows) { throw 'Use install.sh on Linux/macOS.' }
. (Join-Path $PSScriptRoot 'scripts/windows.ps1')
. (Join-Path $PSScriptRoot 'scripts/dependencies.ps1')
$paths = Get-WindVimPaths $AppName
$launchers = @((Join-Path $paths.Bin 'windvim.cmd'), (Join-Path $paths.Bin 'windvim-launch.ps1'))
$targets = @($paths.Config)
if (-not $NoLauncher) { $targets += $launchers }
foreach ($target in $targets) {
    Assert-WindVimTarget $target $PSScriptRoot
    if (-not $Force -and (Test-Path -LiteralPath $target)) { throw "Already exists: $target (use -Force to back it up)" }
}
# Conflicts are rejected before installing any dependencies.
try {
    $dependencies = Install-WindVimDependencies $NoDeps.IsPresent
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
$nvim = $dependencies.Binary
$configBase = Split-Path -Parent $paths.Config
New-Item -ItemType Directory -Force -Path $configBase | Out-Null
$staging = Join-Path $configBase ('.windvim-install-' + [guid]::NewGuid())
Assert-WindVimTarget $staging $PSScriptRoot
$stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + ".$PID"
$deployed = [Collections.Generic.List[string]]::new()
$pathChanged = $false
try {
    New-Item -ItemType Directory -Path $staging | Out-Null
    foreach ($dir in @('lua', 'local-plugins')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $dir) -Destination $staging -Recurse
    }
    foreach ($file in @('init.lua', 'lazy-lock.json', 'lazyvim.json', '.neoconf.json', 'stylua.toml', 'LICENSE', 'NOTICE')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $staging
    }
    $previous = Join-Path $paths.Config '.windvim-owner'
    Assert-WindVimTarget $previous $PSScriptRoot
    $owned = @()
    if (Test-Path -LiteralPath $previous -PathType Leaf) {
        $owned = @(Get-Content -LiteralPath $previous -Encoding utf8)
    }
    $manifest = @($AppName)
    foreach ($target in @($paths.Data, $paths.State, $paths.Cache)) {
        if (-not (Test-Path -LiteralPath $target) -or $target -in $owned -or (Test-WindVimLegacy $paths.Config)) {
            $manifest += $target
        }
    }
    Write-WindVimUtf8 (Join-Path $staging '.windvim-owner') ($manifest -join "`n")
    Backup-WindVimPath $paths.Config $stamp
    $deployed.Add($paths.Config)
    Move-Item -LiteralPath $staging -Destination $paths.Config
    if (-not $NoLauncher) {
        New-Item -ItemType Directory -Force -Path $paths.Bin | Out-Null
        foreach ($launcher in $launchers) {
            Backup-WindVimPath $launcher $stamp
            $deployed.Add($launcher)
        }
        $quotedNvim = $nvim.Replace("'", "''")
        $quotedCompiler = if ($dependencies.Compiler) { $dependencies.Compiler.Replace("'", "''") } else { '' }
        $body = @'
# WindVim launcher appname=__APPNAME__
#Requires -Version 7.0
$previousApp = $env:NVIM_APPNAME
try {
    $env:NVIM_APPNAME = '__APPNAME__'
    if (-not $env:CC -and '__COMPILER__' -ne '') { $env:CC = '__COMPILER__' }
    $binary = if ($env:NVIM_BIN) { $env:NVIM_BIN } else { '__NVIM__' }
    & $binary @args
    $code = $LASTEXITCODE
} finally {
    $env:NVIM_APPNAME = $previousApp
}
exit $code
'@
        Write-WindVimUtf8 $launchers[1] ($body.Replace('__APPNAME__', $AppName).Replace('__NVIM__', $quotedNvim).Replace('__COMPILER__', $quotedCompiler) + "`n")
        Write-WindVimUtf8 $launchers[0] (Get-WindVimCmdLauncher)
        if (-not $NoPath) {
            $userPath = [Environment]::GetEnvironmentVariable('PATH', 'User')
            $entries = @($userPath -split ';' | Where-Object { $_ })
            if ($paths.Bin.TrimEnd('\') -notin @($entries | ForEach-Object { $_.TrimEnd('\') })) {
                $newPath = (@($entries) + $paths.Bin) -join ';'
                [Environment]::SetEnvironmentVariable('PATH', $newPath, 'User')
                $pathChanged = $true
            }
            $env:PATH = $paths.Bin + ';' + $env:PATH
        }
    }
    Write-Host "Installed WindVim: $($paths.Config)"
    if ($NoLauncher) {
        Write-Host "Start in PowerShell: `$env:NVIM_APPNAME = '$AppName'; & '$($nvim.Replace("'", "''"))'"
    } else {
        Write-Host "Start now: & '$($launchers[0])'"
        Write-Host 'Open a new terminal, then run: windvim'
    }
} catch {
    if ($pathChanged) { [Environment]::SetEnvironmentVariable('PATH', $userPath, 'User') }
    $deployed.Reverse()
    foreach ($target in $deployed) {
        if (Test-Path -LiteralPath $target) {
            Move-Item -LiteralPath $target -Destination "$target.failed.$stamp"
        }
        if (Test-Path -LiteralPath "$target.backup.$stamp") {
            Move-Item -LiteralPath "$target.backup.$stamp" -Destination $target
        }
    }
    throw
} finally {
    if (Test-Path -LiteralPath $staging) {
        Assert-WindVimTarget $staging $PSScriptRoot
        Remove-Item -LiteralPath $staging -Recurse -Force
    }
}
