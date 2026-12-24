"""Run the real WindVim settings store in a temporary state directory."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
NVIM = os.environ.get('NVIM_BIN', 'nvim')


@unittest.skipUnless(shutil.which(NVIM), 'Neovim is required')
class SettingsTests(unittest.TestCase):
    def run_lua(self, code):
        with tempfile.TemporaryDirectory() as tmp:
            script = Path(tmp) / 'settings.lua'
            script.write_text('''
vim.opt.rtp:prepend(vim.fn.getcwd())
local s = require('windvim.settings.store')
local function write(data)
  vim.fn.mkdir(vim.fn.fnamemodify(s.path, ':h'), 'p')
  vim.fn.writefile({data}, s.path)
end
local function read() return vim.json.decode(vim.fn.readfile(s.path)[1]) end
''' + code, encoding='utf8')
            env = dict(os.environ, NVIM_APPNAME='windvim-settings-test', XDG_STATE_HOME=tmp)
            result = subprocess.run([NVIM, '--headless', '-u', 'NONE', '-i', 'NONE', '-l', str(script)],
                                    cwd=ROOT, env=env, capture_output=True, text=True, timeout=15)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_concurrent_edits_and_defaults(self):
        self.run_lua('''
local a,b=s.snapshot(),s.snapshot()
assert(not vim.uv.fs_stat(s.path))
b['editor.format']=false
write('{"version":1,"overrides":{"ai.limit":1,"custom":42}}')
assert(s.save(a,b)=='saved')
assert(s.get('ai.limit')==1 and s.get('editor.format')==false)
assert(read().overrides.custom==42)
b['ai.limit']=2
assert(s.save(a,b)=='conflict' and read().overrides['ai.limit']==1)
assert(s.save(a,b,'overwrite')=='saved')
assert(s.save(s.snapshot(),a)=='saved')
assert(vim.deep_equal(read().overrides,{custom=42}))
vim.fn.writefile({},s.path..'.lock')
assert(not pcall(s.save,a,b))
assert(vim.fn.filereadable(s.path..'.lock')==1)
''')

    def test_recovery(self):
        self.run_lua('''
local initial=s.snapshot()
write('not json')
assert(s.save(initial,initial)=='corrupt')
assert(vim.fn.readfile(s.path)[1]=='not json')
assert(s.save(initial,initial,'backup')=='saved')
assert(vim.fn.readfile(vim.fn.glob(s.path..'.bak-*'))[1]=='not json')
assert(not vim.islist(read().overrides))
write('{"version":2,"overrides":{}}')
assert(s.save(initial,initial,'overwrite')=='newer' and read().version==2)
write('{"version":1,"overrides":{"ai.limit":-2,"appearance.animation":false}}')
s.reload()
assert(s.get('ai.limit')==3 and not s.animation())
''')

    def test_window_preview_and_session_defaults(self):
        self.run_lua('''
vim.g.autoformat=true
vim.opt.wrap=false
vim.opt.number=true
vim.opt.relativenumber=true
local apply=require('windvim.settings.apply')
apply.setup()
local a,b=s.snapshot(),s.snapshot()
local first=vim.api.nvim_get_current_win()
vim.cmd('vsplit')
local second=vim.api.nvim_get_current_win()
local session=apply.session(first)
b['editor.wrap']=true
b['editor.numbers']='off'
b['editor.format']=false
session.preview('editor.wrap',b)
session.preview('editor.numbers',b)
assert(vim.wo[first].wrap and not vim.wo[second].wrap)
assert(not vim.wo[first].number and vim.wo[second].number)
session.restore()
assert(vim.wo[first].number and not vim.wo[first].wrap)
vim.b.autoformat=true
assert(s.save(a,b)=='saved')
apply.commit(a)
assert(vim.wo[first].wrap and vim.wo[second].wrap)
assert(not vim.g.autoformat and vim.b.autoformat)
assert(not vim.wo[first].number and not vim.wo[second].relativenumber)
''')

    def test_sidekick_applies_layout_on_next_open(self):
        self.run_lua('''
local terminal={open_win=function(self) return self.opts end,is_open=function() return false end}
package.loaded['sidekick.cli.terminal']=terminal
package.loaded['sidekick.config']={cli={win={layout='right',split={width=1/3}}}}
local spec=dofile('lua/plugins/sidekick.lua')[1]
spec.init()
vim.api.nvim_exec_autocmds('User',{pattern='VeryLazy'})
local function open()
  return terminal.open_win(setmetatable({buf=1,opts={}},{__index=terminal}))
end
local first=open()
local a,b=s.snapshot(),s.snapshot()
b['ai.width']='2/5'
b['ai.limit']=1
assert(s.save(a,b)=='saved')
assert(first.split.width==1/3 and open().split.width==0.4)
vim.cmd('vnew')
vim.bo.filetype='sidekick_terminal'
assert(open().layout=='right')
assert(s.save(b,a)=='saved')
assert(open().layout=='bottom')
''')
