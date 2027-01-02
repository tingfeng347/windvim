# Shared Windows paths and ownership rules for the native installers.
Set-StrictMode -Version Latest

function Get-WindVimAbsolutePath([string]$Value) {
    if (-not [IO.Path]::IsPathFullyQualified($Value)) {
        throw "Path must be absolute: $Value"
    }
    [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($Value))
}

function Test-WindVimLegacy([string]$Config) {
    $notice = Join-Path $Config 'NOTICE'
    return (-not (Test-Path -LiteralPath (Join-Path $Config '.windvim-owner')) -and
        (Test-Path -LiteralPath (Join-Path $Config 'lua/windvim/first_run.lua') -PathType Leaf) -and
        (Test-Path -LiteralPath $notice -PathType Leaf) -and
        (Get-Content -LiteralPath $notice -TotalCount 1) -ceq 'WindVim')
}

function Get-WindVimPaths([string]$AppName) {
    if ($AppName -cnotmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]*$') {
        throw 'App name must contain only letters, digits, _ or -'
    }
    $local = [Environment]::GetFolderPath('LocalApplicationData')
    if ($env:LOCALAPPDATA) { $local = $env:LOCALAPPDATA }
    $configBase = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { $local }
    $dataBase = if ($env:XDG_DATA_HOME) { $env:XDG_DATA_HOME } else { $local }
    $stateBase = if ($env:XDG_STATE_HOME) { $env:XDG_STATE_HOME } else { $local }
    $cacheBase = if ($env:XDG_CACHE_HOME) { $env:XDG_CACHE_HOME } else { [IO.Path]::GetTempPath() }
    # Windows treats WindVim and windvim as the same directory.
    $bin = if ($env:WINDVIM_BIN_DIR) { $env:WINDVIM_BIN_DIR } else { Join-Path $local 'WindVim-tools/bin' }
    @{
        Config = Join-Path (Get-WindVimAbsolutePath $configBase) $AppName
        Data = Join-Path (Get-WindVimAbsolutePath $dataBase) "$AppName-data"
        State = Join-Path (Get-WindVimAbsolutePath $stateBase) "$AppName-data"
        Cache = Join-Path (Get-WindVimAbsolutePath $cacheBase) $AppName
        Bin = Get-WindVimAbsolutePath $bin
    }
}

function Assert-WindVimTarget([string]$Path, [string]$Source) {
    $target = Get-WindVimAbsolutePath $Path
    $sourcePath = (Get-WindVimAbsolutePath $Source) + [IO.Path]::DirectorySeparatorChar
    if ($sourcePath.StartsWith($target + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Source is inside the install/uninstall target: $target"
    }
    # Do not traverse junctions or symbolic links while moving/removing targets.
    $parent = $target
    while ($parent) {
        if (Test-Path -LiteralPath $parent) {
            $item = Get-Item -LiteralPath $parent -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Refusing a symbolic link or junction in target path: $parent"
            }
        }
        $parent = [IO.Path]::GetDirectoryName($parent)
    }
}

function Write-WindVimUtf8([string]$Path, [string]$Content) {
    [IO.File]::WriteAllText($Path, $Content, [Text.UTF8Encoding]::new($false))
}

function Backup-WindVimPath([string]$Path, [string]$Stamp) {
    if (Test-Path -LiteralPath $Path) {
        Move-Item -LiteralPath $Path -Destination "$Path.backup.$Stamp"
        Write-Host "Backup: $Path.backup.$Stamp"
    }
}

function Get-WindVimCmdLauncher {
    "@echo off`r`npwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"%~dp0windvim-launch.ps1`" %*`r`n"
}

function Get-WindVimNeovim([string]$Command) {
    # Query the running executable: package managers may expose nvim through a .bat shim.
    $probe = Join-Path ([IO.Path]::GetTempPath()) ("windvim-probe-" + [guid]::NewGuid() + '.lua')
    $output = "$probe.json"
    try {
        Write-WindVimUtf8 $probe 'vim.fn.writefile({vim.json.encode({version=vim.version(),binary=vim.v.progpath})}, arg[1])'
        # This also supports explicit NVIM_BIN PowerShell shims without a stale native exit code.
        $LASTEXITCODE = 0
        & $Command --clean --headless -i NONE -l $probe $output
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $output)) {
            throw "Could not run Neovim: $Command"
        }
        $value = Get-Content -LiteralPath $output -Raw -Encoding utf8 | ConvertFrom-Json
        if ($value.version.major -eq 0 -and $value.version.minor -lt 12) {
            throw 'Windows requires Neovim >= 0.12.0 for the bundled nvim-treesitter lock.'
        }
        $value.binary
    } finally {
        Remove-Item -LiteralPath $probe, $output -Force -ErrorAction SilentlyContinue
    }
}
