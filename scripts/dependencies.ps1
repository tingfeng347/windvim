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

function Install-WindVimScoop {
    $principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw '请关闭管理员窗口，直接双击“安装 WindVim.cmd”，无需以管理员身份运行。'
    }
    $installer = Join-Path ([IO.Path]::GetTempPath()) ("windvim-scoop-" + [guid]::NewGuid() + '.ps1')
    try {
        Write-Host '正在从 https://get.scoop.sh 下载并安装 Scoop，请稍候…'
        Invoke-RestMethod -Uri 'https://get.scoop.sh' -OutFile $installer -TimeoutSec 90 -ErrorAction Stop
        & (Join-Path $PSHOME 'pwsh.exe') -NoProfile -ExecutionPolicy Bypass -File $installer | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Scoop 安装程序退出码 $LASTEXITCODE" }
    } catch {
        throw "Scoop 安装失败。请检查网络后重试，或访问 https://scoop.sh/ 查看安装说明。原始错误：$_"
    } finally {
        Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
    }
    $env:PATH = [Environment]::GetEnvironmentVariable('PATH', 'User') + ';' + $env:PATH
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        throw '暂时找不到 Scoop。请重新打开安装窗口后再试。'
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
        if ($NoDeps) {
            throw ("Missing tools: " + ($missing -join ', ') + ". Rerun install.cmd without -NoDeps for guided installation.")
        }
        if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
            Write-Host ("电脑还缺少这些工具：" + ($missing -join '、'))
            Write-Host 'Scoop 可以帮你下载并安装这些工具。它会安装到当前用户目录，并把命令目录加入用户 PATH。'
            Write-Host '同意后将下载并运行 Scoop 官方安装脚本 (https://get.scoop.sh)，然后继续安装 WindVim。'
            $answer = Read-Host '是否安装 Scoop 和上述工具？输入 Y 并按回车继续，直接回车或输入 N 取消'
            if ($answer -notin 'Y','yes') { throw '已取消，未安装 Scoop。以后可以重新打开安装程序。' }
            Install-WindVimScoop
        }
        # Adding a bucket requires Git, which is often absent on ZIP installs.
        if ('git' -in $missing -and 'lazygit' -in $missing) {
            & scoop install main/git | Out-Host
            $env:PATH = [Environment]::GetEnvironmentVariable('PATH', 'User') + ';' + $env:PATH
            if ($LASTEXITCODE -ne 0 -or -not (Get-Command git -ErrorAction SilentlyContinue)) {
                throw 'Git 安装失败。请检查网络后重新打开安装程序。'
            }
            $names = @($names | Where-Object { $_ -ne 'main/git' })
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
