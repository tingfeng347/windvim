"""Native Windows installers and shell, using real Neovim and isolated paths."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(os.name == 'nt' and shutil.which('pwsh') and shutil.which('nvim'),
                     'requires native Windows, PowerShell 7 and Neovim')
class WindowsTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='windvim-windows-')
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name) / 'paths with spaces 中文'
        self.config = self.base / 'config'
        self.bin = self.base / 'bin'
        self.env = dict(os.environ, XDG_CONFIG_HOME=str(self.config),
                        XDG_DATA_HOME=str(self.base / 'data'), XDG_STATE_HOME=str(self.base / 'state'),
                        XDG_CACHE_HOME=str(self.base / 'cache'), WINDVIM_BIN_DIR=str(self.bin),
                        NVIM_APPNAME='parent-app', NVIM_BIN=shutil.which('nvim'))
        for name in ('nvim', 'lazyvim'):
            (self.config / name).mkdir(parents=True, exist_ok=True)
            (self.config / name / 'user.lua').write_text('keep me', encoding='utf-8')

    def run_ps(self, script, *args, success=True, env=None):
        result = subprocess.run(['pwsh', '-NoLogo', '-NoProfile', '-File', str(script), *args],
                                env=env or self.env, capture_output=True, text=True,
                                encoding='utf-8', errors='replace', timeout=40)
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        return result

    def install(self, *args, **kwargs):
        return self.run_ps(ROOT / 'install.ps1', '-NoDeps', '-NoPath', *args, **kwargs)

    def test_cmd_reuses_pwsh_and_forwards_options(self):
        result = subprocess.run([str(ROOT / 'install.cmd'), '-NoPath', '-NoDeps', '-NoLauncher',
                                 '-AppName', 'cmd-test'], env=self.env, capture_output=True,
                                input=b'N\r\n', timeout=40)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertTrue((self.config / 'cmd-test/init.lua').is_file())
        self.assertFalse(self.bin.exists())

    def test_cmd_only_invokes_winget_after_consent(self):
        # Never call the real package manager, even if the machine has WinGet.
        script = self.base / 'install.cmd'
        source = (ROOT / 'install.cmd').read_text(encoding='ascii')
        source = source.replace('pwsh.exe', 'missing-pwsh.exe')
        source = source.replace('winget.exe', 'mock-winget.cmd').replace(
            '"%WINDVIM_WINGET%" install', 'call "%WINDVIM_WINGET%" install')
        script.write_text(source, encoding='ascii')
        marker = self.base / 'winget-args.txt'
        mock = self.base / 'mock-winget.cmd'
        mock.write_text('@echo off\necho %*>"%~dp0winget-args.txt"\nexit /b 1\n', encoding='ascii')
        env = dict(self.env, PATH=str(self.base), PROGRAMFILES=str(self.base))
        for answer in (b'N\r\n', b'', b'Y\r\n'):
            result = subprocess.run([str(script)], input=answer, env=env, capture_output=True, timeout=15)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b'Install the latest stable PowerShell', result.stdout)
            self.assertEqual(marker.exists(), answer.startswith(b'Y'), result.stdout + result.stderr)
        self.assertEqual(marker.read_text().strip(), 'install --id Microsoft.PowerShell --exact --source winget')
        self.assertFalse((self.config / 'windvim').exists())
        # Model the new executable becoming available after a successful install.
        mock.write_text('@echo off\nset "PATH=%REAL_PWSH_DIR%;%PATH%"\nexit /b 0\n', encoding='ascii')
        env['REAL_PWSH_DIR'] = str(Path(shutil.which('pwsh')).parent)
        script.write_text(source.replace('call :findPwsh', 'set "WINDVIM_PWSH="', 1)
                          .replace('missing-pwsh.exe', 'pwsh.exe'), encoding='ascii')
        (self.base / 'install.ps1').write_text('Write-Host "resumed $args"', encoding='ascii')
        result = subprocess.run([str(script), '-NoPath'], input=b'Y\r\n', env=env,
                                capture_output=True, timeout=15)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(b'resumed -NoPath', result.stdout)

    def test_install_native_paths_and_both_launchers_forward_arguments(self):
        self.install()
        target = self.config / 'windvim'
        self.assertEqual((target / 'init.lua').read_bytes(), (ROOT / 'init.lua').read_bytes())
        self.assertTrue((target / 'local-plugins/lazyvim-i18n.nvim/lua/lazyvim_i18n/init.lua').is_file())
        self.assertFalse((target / '.git').exists())
        self.assertFalse((target / 'docs').exists())
        probe = self.base / 'argument probe.lua'
        probe.write_text("vim.fn.writefile({vim.json.encode({app=vim.env.NVIM_APPNAME,args={arg[2],arg[3]},"
                         "config=vim.fn.stdpath('config'),data=vim.fn.stdpath('data'),"
                         "state=vim.fn.stdpath('state'),cache=vim.fn.stdpath('cache')})},arg[1])", encoding='utf-8')
        for kind in ('ps1', 'cmd'):
            output = self.base / ('result ' + kind + '.json')
            args = ['--clean', '--headless', '-i', 'NONE', '-l', str(probe), str(output), 'file name 中文.lua', '+set nu']
            if kind == 'ps1':
                self.run_ps(self.bin / 'windvim-launch.ps1', *args)
            else:
                result = subprocess.run([str(self.bin / 'windvim.cmd'), *args], env=self.env,
                                        capture_output=True, timeout=20)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            data = json.loads(output.read_text(encoding='utf-8'))
            self.assertEqual(data['app'], 'windvim')
            self.assertEqual(data['args'], ['file name 中文.lua', '+set nu'])
            for name, path in dict(config=target, data=self.base / 'data/windvim-data',
                                   state=self.base / 'state/windvim-data', cache=self.base / 'cache/windvim').items():
                self.assertEqual(Path(data[name]), path)
        for name in ('nvim', 'lazyvim'):
            self.assertEqual((self.config / name / 'user.lua').read_text(), 'keep me')

    def test_existing_config_refused_then_force_backs_up(self):
        target = self.config / 'windvim'
        target.mkdir()
        (target / 'mine.lua').write_text('my config')
        self.install(success=False)
        self.assertFalse(self.bin.exists())
        self.install('-Force')
        backup, = self.config.glob('windvim.backup.*')
        self.assertEqual((backup / 'mine.lua').read_text(), 'my config')

    def test_existing_launcher_is_protected_before_config_changes(self):
        self.bin.mkdir()
        (self.bin / 'windvim.cmd').write_text('unrelated')
        self.install(success=False)
        self.assertFalse((self.config / 'windvim').exists())
        self.install('-Force')
        backup, = self.bin.glob('windvim.cmd.backup.*')
        self.assertEqual(backup.read_text(), 'unrelated')

    def test_default_launcher_survives_config_backup_when_requested(self):
        env = dict(self.env, LOCALAPPDATA=str(self.base))
        for key in ('WINDVIM_BIN_DIR', 'XDG_CONFIG_HOME'):
            env.pop(key, None)
        self.install(env=env)
        launcher = self.base / 'WindVim-tools/bin/windvim.cmd'
        self.assertTrue(launcher.is_file())
        self.run_ps(ROOT / 'uninstall.ps1', '-NoLauncher', env=env)
        self.assertFalse((self.base / 'windvim').exists())
        self.assertTrue(launcher.is_file())

    def test_custom_app_without_launcher(self):
        self.install('-AppName', 'windvim-test', '-NoLauncher')
        self.assertTrue((self.config / 'windvim-test/init.lua').exists())
        self.assertFalse(self.bin.exists())

    def test_invalid_name_relative_path_and_source_target_are_rejected(self):
        for name in ('../nvim', '.', '', 'bad/name'):
            self.install('-AppName', name, success=False)
        self.install(env=dict(self.env, XDG_DATA_HOME='relative'), success=False)
        # A ZIP checkout may have any name. Never target a sibling of the real source.
        source = self.config / 'windvim'
        source.mkdir()
        shutil.copyfile(ROOT / 'install.ps1', source / 'install.ps1')
        shutil.copytree(ROOT / 'scripts', source / 'scripts')
        result = self.run_ps(source / 'install.ps1', '-Force', '-NoDeps', '-NoPath', success=False)
        self.assertIn('Source is inside', result.stderr)
        self.assertTrue((source / 'install.ps1').exists())

    def test_bad_neovim_does_not_replace_config(self):
        self.install(env=dict(self.env, NVIM_BIN=str(self.base / 'missing.exe')), success=False)
        self.assertFalse((self.config / 'windvim').exists())

    def test_old_neovim_is_rejected_with_the_parser_minimum(self):
        old_nvim = self.base / 'old nvim.ps1'
        version = json.dumps({'version': {'major': 0, 'minor': 11, 'patch': 5}, 'binary': 'old.exe'})
        old_nvim.write_text(
            f"[IO.File]::WriteAllText($args[-1], '{version}', [Text.UTF8Encoding]::new($false))",
            encoding='utf-8',
        )
        result = self.install(env=dict(self.env, NVIM_BIN=str(old_nvim)), success=False)
        self.assertIn('Neovim >= 0.12.0', result.stderr)
        self.assertFalse((self.config / 'windvim').exists())

    def test_double_click_setup_keeps_result_visible(self):
        setup = self.base / '安装 WindVim.cmd'
        shutil.copyfile(ROOT / setup.name, setup)
        for code in (0, 1):
            (self.base / 'install.cmd').write_text(f'@exit /b {code}\n', encoding='ascii')
            result = subprocess.run([str(setup)], input=b'\r\n', env=self.env,
                                    capture_output=True, timeout=15)
            self.assertEqual(result.returncode, code, result.stdout + result.stderr)
            self.assertIn('安装完成！' if code == 0 else '安装未完成', result.stdout.decode('utf8'))

    def test_scoop_bootstrap_consent_and_git_order(self):
        probe = self.base / 'scoop-probe.ps1'
        probe.write_text(r'''
$ErrorActionPreference = 'Stop'
. (Join-Path $env:TEST_ROOT 'scripts/dependencies.ps1')
function Get-WindVimCompiler { 'compiler.exe' }
function Get-WindVimNeovim { 'editor.exe' }
function Get-Command {
    param($Name, $ErrorAction)
    if ($Name -eq 'scoop' -and -not $script:ready) { return }
    if ($Name -in 'git','lazygit' -and -not $script:complete -and
        -not ($Name -eq 'git' -and $script:git)) { return }
    'available'
}
function Read-Host { $script:asked++; return $script:answer }
function Install-WindVimScoop { $script:boot++; $script:ready = $true }
function scoop {
    $global:LASTEXITCODE = 0
    $script:calls += "$args"
    if ("$args" -eq 'install main/git') { $script:git = $true }
    if ("$args" -eq 'install extras/lazygit') { $script:complete = $true }
}
$script:asked = $script:boot = 0
$script:calls = @()
foreach ($script:answer in 'N','','maybe','Y') {
    try { Install-WindVimDependencies ($answer -eq 'Y') }
    catch { if ($_.Exception.Message -notmatch '已取消|Missing tools') { throw } }
}
if ($asked -ne 3 -or $boot -or $calls.Count) { throw 'Unexpected installation or prompt' }
$script:answer = 'y'
$result = Install-WindVimDependencies $false
if ($result.Binary -ne 'editor.exe' -or $boot -ne 1 -or
    ($calls -join ',') -ne 'install main/git,bucket list,bucket add extras,install extras/lazygit') {
    throw "Unexpected installation sequence: $calls"
}
$script:ready = $false
$null = Install-WindVimDependencies $false
if ($asked -ne 4) { throw 'Prompted despite all tools being available' }
''', encoding='utf-8')
        self.run_ps(probe, env=dict(self.env, TEST_ROOT=str(ROOT)))

    def test_scoop_output_does_not_replace_the_selected_binary(self):
        probe = self.base / 'dependencies.ps1'
        probe.write_text(r'''
$ErrorActionPreference = 'Stop'
. (Join-Path $env:TEST_ROOT 'scripts/windows.ps1')
. (Join-Path $env:TEST_ROOT 'scripts/dependencies.ps1')
$script:installed = $false
function Get-Command {
    param([string[]]$Name, $ErrorAction)
    if ($Name[0] -in 'tree-sitter','lazygit' -and -not $script:installed) { return }
    [pscustomobject]@{ Name=$Name[0]; Source='present' }
}
function Get-WindVimCompiler { 'compiler.exe' }
function Get-WindVimNeovim { 'selected-nvim.exe' }
function scoop {
    $global:LASTEXITCODE = 0
    if ("$args" -eq 'bucket list') { return [pscustomobject]@{Name='main'} }
    if ("$args" -eq 'bucket add extras') { $script:extras = $true; return }
    if (-not $script:extras -or "$args" -ne 'install main/tree-sitter extras/lazygit') { throw "Unexpected Scoop arguments: $args" }
    $script:installed = $true
    Write-Output 'Scoop installation chatter'
}
$result = Install-WindVimDependencies $false
if ($result -isnot [hashtable] -or $result.Binary -ne 'selected-nvim.exe' -or $result.Compiler -ne 'compiler.exe') {
    throw 'Dependency installer returned tool output instead of the selected executable'
}
''', encoding='utf-8')
        self.run_ps(probe, env=dict(self.env, TEST_ROOT=str(ROOT)))

    def test_launcher_failure_restores_old_config(self):
        self.install('-NoLauncher')
        (self.config / 'windvim/mine').touch()
        self.bin.write_text('blocked')
        self.install('-Force', success=False)
        self.assertTrue((self.config / 'windvim/mine').exists())
        self.assertEqual(self.bin.read_text(), 'blocked')

    def test_unowned_config_is_preserved(self):
        self.run_ps(ROOT / 'uninstall.ps1', '-AppName', 'nvim', '-Purge', success=False)
        self.assertTrue((self.config / 'nvim/user.lua').exists())

    def test_uninstall_preserves_data_then_purge_removes_only_app_data(self):
        self.install()
        folders = [self.base / 'data/windvim-data', self.base / 'state/windvim-data', self.base / 'cache/windvim']
        other = self.base / 'data/nvim-data'
        for path in [*folders, other]:
            path.mkdir(parents=True)
            (path / 'keep').write_text('data')
        self.run_ps(ROOT / 'uninstall.ps1')
        self.assertFalse((self.config / 'windvim').exists())
        self.assertFalse((self.bin / 'windvim.cmd').exists())
        self.assertFalse((self.bin / 'windvim-launch.ps1').exists())
        self.assertTrue(all(path.exists() for path in folders))
        self.run_ps(ROOT / 'uninstall.ps1', '-Purge')
        self.assertTrue(all(not path.exists() for path in folders))
        self.assertTrue((other / 'keep').exists())
        self.assertTrue(list(self.config.glob('windvim.backup.*')))

    def test_uninstall_keeps_unrelated_launcher(self):
        self.install()
        (self.bin / 'windvim.cmd').write_text('unrelated')
        self.run_ps(ROOT / 'uninstall.ps1')
        self.assertEqual((self.bin / 'windvim.cmd').read_text(), 'unrelated')

    def test_junction_outside_target_is_rejected_before_purge(self):
        self.install()
        outside = self.base / 'outside'
        outside.mkdir()
        (outside / 'keep').write_text('data')
        junction = self.base / 'data/windvim-data'
        junction.parent.mkdir()
        script = self.base / 'junction.ps1'
        script.write_text('New-Item -ItemType Junction -Path $args[0] -Target $args[1] | Out-Null', encoding='utf-8')
        self.run_ps(script, str(junction), str(outside))
        self.run_ps(ROOT / 'uninstall.ps1', '-Purge', success=False)
        self.assertTrue((outside / 'keep').exists())
        self.assertTrue((self.config / 'windvim').exists())

    def test_powershell_utf8_shell_and_exit_code(self):
        probe = self.base / 'shell probe.lua'
        probe.write_text(r'''
vim.opt.rtp:prepend(vim.env.TEST_ROOT)
dofile(vim.env.TEST_ROOT .. '/lua/config/options.lua')
assert(vim.o.shell:find('pwsh', 1, true))
local text = vim.fn.system("Write-Output '中文 shell'; Write-Error 'stderr 测试'")
assert(text:find('中文 shell', 1, true), text)
assert(text:find('stderr 测试', 1, true), text)
local error = vim.fn.system('exit 7')
assert(vim.v.shell_error == 7, error)
''', encoding='utf-8')
        self.run_ps(self._nvim_script(), '--clean', '--headless', '-i', 'NONE', '-l', str(probe),
                    env=dict(self.env, TEST_ROOT=str(ROOT)))

    def _nvim_script(self):
        path = self.base / 'run nvim.ps1'
        path.write_text('& $env:NVIM_BIN @args; exit $LASTEXITCODE', encoding='utf-8')
        return path


if __name__ == '__main__':
    unittest.main()
