"""Native attached-UI regression tests; uv run --with pynvim python -m unittest discover -s tests."""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
HAS_PYNVIM = importlib.util.find_spec('pynvim') is not None


@unittest.skipUnless(os.name == 'nt' and HAS_PYNVIM and shutil.which('nvim'),
                     'requires native Windows, Neovim and pynvim (uv run --with pynvim)')
class WindowsUITests(unittest.TestCase):
    def setUp(self):
        import pynvim
        self.tmp = tempfile.TemporaryDirectory(prefix='windvim-ui-')
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name) / 'native UI 中文'
        self.config = self.base / 'config/windvim'
        (self.config / 'lua/config').mkdir(parents=True)
        shutil.copytree(ROOT / 'lua/windvim', self.config / 'lua/windvim')
        # Keep the real worker, progress protocol and UI; isolate network/plugin builds.
        (self.config / 'lua/config/lazy.lua').write_text(r'''
vim.wait(500, function() return false end)
local path = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
vim.fn.mkdir(path .. '/lua/lazy', 'p')
vim.fn.writefile({'return {}'}, path .. '/lua/lazy/init.lua')
package.loaded['lazy.core.config'] = {
  plugins={fixture={dir=path,_={installed=true}}},spec={notifs={}}
}
vim.g.fixture_loaded = vim.fn.getpid()
''', encoding='utf-8')
        original_env = dict(os.environ)
        self.addCleanup(self.restore_env, original_env)
        os.environ.update(NVIM_APPNAME='windvim', XDG_CONFIG_HOME=str(self.base / 'config'),
                          XDG_DATA_HOME=str(self.base / 'data'), XDG_STATE_HOME=str(self.base / 'state'),
                          XDG_CACHE_HOME=str(self.base / 'cache'), WINDVIM_ANIMATION='1')
        probe = self.base / 'binary.lua'
        output = self.base / 'binary.txt'
        probe.write_text('vim.fn.writefile({vim.v.progpath},arg[1])', encoding='utf-8')
        subprocess.run([shutil.which('nvim'), '--clean', '--headless', '-i', 'NONE', '-l', str(probe), str(output)],
                       check=True, capture_output=True, timeout=15)
        binary = output.read_text(encoding='utf-8').strip()
        self.nvim = pynvim.attach('child', argv=[binary, '--embed', '-u', 'NONE', '-i', 'NONE', '-n'])
        self.addCleanup(self.close_nvim)
        self.nvim.ui_attach(140, 45, rgb=True, ext_linegrid=True)
        self.nvim.exec_lua('vim.opt.rtp:prepend(...)', str(self.config))

    def restore_env(self, env):
        os.environ.clear()
        os.environ.update(env)

    def close_nvim(self):
        try:
            self.nvim.command('qa!')
        except Exception:
            pass
        self.nvim.close()

    def test_first_run_chinese_home_background_worker_and_same_process_transition(self):
        self.nvim.exec_lua('dofile(...)', str(ROOT / 'init.lua'))
        self.assertTrue(self.nvim.vars['windvim_installing'])
        text = self.nvim.exec_lua(r"return table.concat(vim.api.nvim_buf_get_lines(0,0,-1,false),'\n')")
        self.assertIn('W I N D V I M', text)
        self.assertIn('WindVim', text)
        pid = self.nvim.funcs.getpid()
        deadline = time.monotonic() + 12
        while time.monotonic() < deadline and self.nvim.vars.get('windvim_installing', True):
            self.nvim.eval('1')
            time.sleep(0.1)
        self.assertFalse(self.nvim.vars['windvim_installing'])
        self.assertEqual(self.nvim.vars['fixture_loaded'], pid)
        state = json.loads((self.base / 'data/windvim-data/first-run.json').read_text(encoding='utf-8'))
        self.assertTrue(state['ok'])
        self.assertEqual(state['installed'], 1)
        self.assertTrue(self.nvim.exec_lua("return require('windvim.install_state').ready()"))

    def test_attached_powershell_terminal_keeps_chinese_output(self):
        self.nvim.exec_lua('dofile(...)', str(ROOT / 'lua/config/options.lua'))
        self.nvim.exec_lua(r'''
vim.cmd.enew()
vim.g.terminal_done = false
local job = vim.fn.jobstart({vim.fn.exepath('pwsh'), '-NoLogo', '-NoProfile', '-Command',
  "[Console]::OutputEncoding=[Text.UTF8Encoding]::new(); Write-Output '中文 terminal'"},
  {term=true, on_exit=function(_, code) vim.g.terminal_done=true; vim.g.terminal_code=code end})
assert(job > 0)
''')
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline and not self.nvim.vars['terminal_done']:
            self.nvim.eval('1')
            time.sleep(0.1)
        self.assertTrue(self.nvim.vars['terminal_done'])
        self.assertEqual(self.nvim.vars['terminal_code'], 0)
        self.nvim.eval('1')
        text = '\n'.join(self.nvim.current.buffer[:])
        self.assertIn('中文 terminal', text)


if __name__ == '__main__':
    unittest.main()
