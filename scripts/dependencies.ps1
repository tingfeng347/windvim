# Core tools are checked even with -NoDeps; AI tools and credentials stay user managed.
function Get-WindVimCompiler {
    $candidates = @('gcc.exe', 'clang.exe', 'cl.exe')
    if ($env:CC) { $candidates = @($env:CC) + $candidates }
    foreach ($name in $candidates) {
        $tool = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $tool) { continue }
        if ($tool.Name -eq 'cl.exe') { return $tool.Source }
        $triple = & $tool.Source -dumpmachine 2>$null
        if ($LASTEXITCODE -eq 0 -and $triple -match 'x86_64|aarch64') { return $tool.Source }
    }
}

function Install-WindVimDependencies([bool]$NoDeps) {
    $packages = [ordered]@{ git = 'git'; rg = 'ripgrep'; fd = 'fd'; node = 'nodejs-lts' }
    if (-not $env:NVIM_BIN) { $packages['nvim'] = 'neovim' }
    $compiler = $null
    if (-not $NoDeps) {
        $packages['tree-sitter'] = 'tree-sitter'
        $packages['lazygit'] = 'lazygit'
        # Prefer a complete MinGW toolchain (including the linker), not bare LLVM.
        $compiler = Get-WindVimCompiler
        if (-not $compiler) { $packages['gcc'] = 'gcc' }
    }
    $missing = @($packages.Keys | Where-Object { -not (Get-Command $_ -ErrorAction SilentlyContinue) })
    # A 32-bit gcc can exist and still be unusable for a 64-bit Neovim.
    if (-not $NoDeps -and -not $compiler -and 'gcc' -notin $missing) { $missing += 'gcc' }
    if ($missing.Count -gt 0) {
        $names = @($missing | ForEach-Object {
            if ($_ -eq 'lazygit') { 'extras/lazygit' } else { "main/$($packages[$_])" }
        })
        if ($NoDeps -or -not (Get-Command scoop -ErrorAction SilentlyContinue)) {
            throw ("Missing tools: " + ($missing -join ', ') + ". Install Scoop, then run: scoop install " + ($names -join ' '))
        }
        if ('lazygit' -in $missing -and 'extras' -notin @(& scoop bucket list | Select-Object -ExpandProperty Name)) {
            & scoop bucket add extras | Out-Host
            if ($LASTEXITCODE -ne 0) { throw 'Cannot add the Scoop extras bucket for lazygit.' }
        }
        & scoop install @names | Out-Host
        if ($LASTEXITCODE -ne 0) { throw 'Scoop dependency installation failed; fix the reported error and rerun install.ps1.' }
        # Scoop can update user PATH without refreshing this already running process.
        $env:PATH = [Environment]::GetEnvironmentVariable('PATH', 'User') + ';' + $env:PATH
        foreach ($command in $missing) {
            if (-not (Get-Command $command -ErrorAction SilentlyContinue)) { throw "Tool still missing after installation: $command" }
        }
        if ('gcc' -in $missing) {
            # Use the installed toolchain even if an older 32-bit MinGW precedes it in PATH.
            $prefix = & scoop prefix gcc
            if ($LASTEXITCODE -ne 0) { throw 'Cannot locate the installed GCC toolchain.' }
            $compiler = Join-Path ($prefix | Select-Object -Last 1) 'bin/gcc.exe'
            $triple = & $compiler -dumpmachine
            if ($LASTEXITCODE -ne 0 -or $triple -notmatch 'x86_64|aarch64') { throw 'A matching 64-bit C compiler is required.' }
        }
    }
    foreach ($command in @('pwsh', 'curl.exe', 'tar.exe')) {
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) { throw "Required Windows tool missing: $command" }
    }
    $command = if ($env:NVIM_BIN) { $env:NVIM_BIN } else { 'nvim' }
    @{ Binary = Get-WindVimNeovim $command; Compiler = $compiler }
}
