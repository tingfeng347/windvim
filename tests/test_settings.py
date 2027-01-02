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

    def test_only_direct_kitty_uses_kitty_color_stack(self):
        self.run_lua('''
local api=vim.api
local palette=require('windvim.palette')
require('windvim.terminal_background').windows=function() return false end
local kitty=require('windvim.kitty')
local outputs={}
api.nvim_ui_send=function(seq) table.insert(outputs,seq) end
local ui={term_name='xterm-kitty',stdout_tty=true}
local uis={ui}
api.nvim_list_uis=function() return uis end
vim.env.KITTY_WINDOW_ID='5'
vim.env.TMUX=nil
vim.env.STY=nil
vim.env.ZELLIJ=nil
vim.o.background='light'
vim.g.colors_name='catppuccin-latte'
local function sync()
  api.nvim_exec_autocmds('ColorScheme',{group='WindVimKittyColors'})
end
s.preview=true
for _,name in ipairs({'xterm-256color','xterm-ghostty','screen-256color','tmux-256color'}) do
  ui.term_name=name
  kitty.setup()
  assert(not palette.get().transparent and palette.get().bg=='#eff1f5')
end
ui.term_name='xterm-kitty'
ui.stdout_tty=false
sync()
assert(not kitty.available())
ui.stdout_tty=true
uis[2]=ui
sync()
assert(not kitty.available())
uis[2]=nil
for _,key in ipairs({'TMUX','STY','ZELLIJ'}) do
  vim.env[key]='1'
  sync()
  assert(not kitty.available())
  vim.env[key]=nil
end
assert(#outputs==0)
sync()
sync()
assert(#outputs==1 and outputs[1]:find('30001') and outputs[1]:find('#eff1f5'))
api.nvim_exec_autocmds('VimSuspend',{group='WindVimKittyColors'})
assert(#outputs==2 and outputs[2]:find('30101'))
api.nvim_exec_autocmds('VimResume',{group='WindVimKittyColors'})
assert(#outputs==3)
s.preview=false
sync()
sync()
assert(#outputs==4 and outputs[4]:find('30101') and not palette.get().transparent)
s.preview=nil
vim.g.colors_name='morning'
sync()
assert(#outputs==4)
''')

    def test_windows_profile_owns_background(self):
        self.run_lua('''
vim.env.WT_SESSION='test-host'
vim.env.KITTY_WINDOW_ID='inherited'
local api=vim.api
api.nvim_ui_send=function() error('Do not change Windows Terminal colors') end
local host=require('windvim.terminal_background')
host.setup()
require('windvim.kitty').setup()
assert(host.windows() and not require('windvim.kitty').available())
s.startup='dark'
assert(host.enabled('auto',false) and not host.enabled(true,true))
s.startup='light'
assert(host.enabled('auto',true) and not host.enabled(true,false))
vim.o.columns, vim.o.lines=130,40
require('windvim.settings.ui').open()
local function body() return table.concat(api.nvim_buf_get_lines(0,0,-1,false)," ") end
assert(body():find('颜色主题') and not body():find('透明背景'))
vim.ui.input=function(_,cb) cb('appearance.transparent') end
vim.fn.maparg('/','n',false,true).callback()
assert(body():find('没有匹配项'))
api.nvim_win_close(0,true)
''')

    def test_reversible_terminal_background(self):
        self.run_lua(r"""
local api=vim.api
vim.env.KITTY_WINDOW_ID=nil
vim.env.TMUX=nil
vim.env.STY=nil
vim.env.ZELLIJ=nil
vim.env.WT_SESSION=nil
local host=require('windvim.terminal_background')
host.windows=function() return false end
local ui={term_name='alacritty',stdout_tty=true,chan=1}
api.nvim_list_uis=function() return {ui} end
local out={}
local original="rgb:1/324/4b4b"
api.nvim_ui_send=function(seq)
  if seq:find('11;?',1,true) then
    api.nvim_exec_autocmds('TermResponse',{data={sequence='\027]11;'..original}})
  else table.insert(out,seq) end
end
host.setup()
vim.o.background='light'
vim.g.colors_name='catppuccin-latte'
local function event(name)
  api.nvim_exec_autocmds(name or 'ColorScheme',{group='WindVimTerminalBackground'})
end
s.startup='dark'
s.preview=true
event()
event()
assert(#out==1 and out[1]=='\027]11;#eff1f5\007')
event('VimSuspend')
assert(out[2]=='\027]11;'..original..'\007')
event('VimResume')
assert(out[3]==out[1])
s.preview=false
event()
assert(out[4]==out[2])
s.preview=true
vim.o.background='dark'
vim.g.colors_name='catppuccin-mocha'
event()
assert(out[5]=='\027]11;#1E1E2F\007')
vim.g.colors_name='morning'
event()
assert(out[6]==out[2])
vim.g.colors_name='catppuccin-mocha'
event()
event('VimLeavePre')
assert(out[8]==out[2])
""")

    def test_unreported_background_preserves_contrast(self):
        self.run_lua(r"""
local api=vim.api
vim.env.KITTY_WINDOW_ID=nil
vim.env.WT_SESSION=nil
vim.env.TMUX=nil
vim.env.STY=nil
vim.env.ZELLIJ=nil
local host=require('windvim.terminal_background')
host.windows=function() return false end
api.nvim_list_uis=function() return {{term_name='xterm',stdout_tty=true,chan=1}} end
api.nvim_ui_send=function(seq)
  assert(seq:find('11;?',1,true))
  api.nvim_exec_autocmds('TermResponse',{data={sequence='\027]11;rgb:aaaa/ffff/3333;bad'}})
  api.nvim_exec_autocmds('TermResponse',{data={sequence='\027[0n'}})
end
host.setup()
s.startup='dark'
assert(host.enabled(true,false) and not host.enabled(true,true))
assert(not host.enabled(false,false))
""")

    def test_manager_layout_on_resize(self):
        self.run_lua('''
vim.o.columns, vim.o.lines = 110, 34
require('windvim.settings.ui').open()
local function check(width, height, col, row)
  local win = vim.api.nvim_get_current_win()
  local cfg = vim.api.nvim_win_get_config(win)
  assert(cfg.width == width and cfg.col == col, vim.inspect(cfg))
  assert(cfg.height == height and cfg.row == row, vim.inspect(cfg))
  assert(vim.api.nvim_buf_line_count(0) == height)
  assert(row + height + 2 <= vim.o.lines)
end
check(88, 27, 10, 2)
vim.o.columns, vim.o.lines = 171, 49
vim.api.nvim_exec_autocmds('VimResized', {})
check(136, 39, 16, 4)
vim.o.columns, vim.o.lines = 76, 24
vim.api.nvim_exec_autocmds('VimResized', {})
check(60, 19, 7, 1)
vim.api.nvim_win_close(0, true)
''')

    def test_manager_long_lists(self):
        self.run_lua('''
vim.o.columns, vim.o.lines = 110, 24
local schema = require('windvim.settings.schema')
for i = 1, 40 do
  table.insert(schema.groups, #schema.groups, {'Group '..i, 'Group '..i})
  local item = vim.deepcopy(schema.items[1])
  item.name = {'Item '..i, 'Item '..i}
  table.insert(schema.items, item)
end
require('windvim.settings.ui').open()
local function press(key) vim.fn.maparg(key, 'n', false, true).callback() end
press('k')
assert(vim.api.nvim_get_current_line():find('Item 40'))
press('h')
for i = 1, #schema.groups - 2 do press('j') end
assert(vim.api.nvim_get_current_line():find('Group 40'))
vim.api.nvim_win_close(0, true)
''')

    def test_catalog_and_export(self):
        self.run_lua('''
local schema=require('windvim.settings.schema')
local transfer=require('windvim.settings.transfer')
local a,b=s.snapshot(),s.snapshot()
assert(#schema.groups==14 and #schema.items==vim.tbl_count(schema.by_key))
for _,f in ipairs(schema.items) do
  assert(f.group<#schema.groups and schema.groups[f.group] and f.section and f.when,f.key)
  assert(schema.option(f,f.default),f.key)
  if f.range then
    assert(schema.option(f,f.range.min) and schema.option(f,f.range.max),f.key)
    assert(not schema.option(f,f.range.max+1) and not schema.option(f,f.range.min-1))
    assert(not schema.option(f,f.range.min+0.5))
    b[f.key]=f.range.max
  else
    b[f.key]=f.options[#f.options][1]
  end
end
local path=vim.env.XDG_STATE_HOME..'/preferences.json'
transfer.export(path,b)
assert(vim.deep_equal(transfer.import(path),b))
assert(not pcall(transfer.export,path,a))
assert(s.save(a,b)=='saved')
s.reload()
b.locale=nil
assert(vim.deep_equal(s.snapshot(),b))
for _,bad in ipairs({'{"version":2,"preferences":{}}','{"version":1,"preferences":{"terminal.shell":"bad"}}','{"version":1,"preferences":{"cmp.delay":-1}}'}) do
  vim.fn.writefile({bad},path)
  assert(not pcall(transfer.import,path))
end
''')

    def test_arrows_navigate_without_editing(self):
        self.run_lua('''
vim.o.columns, vim.o.lines = 140, 40
require('windvim.settings.ui').open()
local function press(key) vim.fn.maparg(key,'n',false,true).callback() end
local function line() return vim.api.nvim_get_current_line() end
local function clean()
  assert(not vim.fn.getline(1):find('未保存'))
  assert(not vim.uv.fs_stat(s.path))
end
assert(vim.fn.getline('$'):find('← → 跳转'))
press('<Right>')
assert(line():find('颜色主题'))
press('j')
press('<CR>')
press('j')
press('<Left>')
assert(line():find('› 外观与主题'))
press('<Left>')
press('j')
press('<Right>')
assert(line():find('首页动画'))
press('<Right>')
press('j')
press('j')
local number=line()
assert(number:find('动画帧间隔'))
press('<Left>')
press('<Right>')
press('<Right>')
assert(line()==number)
clean()
vim.api.nvim_win_close(0,true)
''')

    def test_single_column_navigation(self):
        self.run_lua('''
vim.o.columns, vim.o.lines = 70, 24
require('windvim.settings.ui').open()
local function press(key) vim.fn.maparg(key,'n',false,true).callback() end
assert(vim.fn.getline('$'):find('切换分类'))
press('<Right>')
assert(vim.api.nvim_get_current_line():find('首页动画'))
press('<CR>')
local draft=vim.api.nvim_get_current_line()
assert(draft:find('关'))
press('<Left>')
assert(vim.api.nvim_get_current_line():find('颜色主题'))
press('<Right>')
assert(vim.api.nvim_get_current_line()==draft)
assert(not vim.uv.fs_stat(s.path))
vim.api.nvim_win_close(0,true)
''')

    def test_search_input_filter_and_draft(self):
        self.run_lua('''
vim.o.columns, vim.o.lines = 140, 40
require('windvim.settings.apply').setup()
require('windvim.settings.ui').open()
local function press(key) vim.fn.maparg(key,'n',false,true).callback() end
local function input(key,str)
  vim.ui.input=function(_,cb) cb(str) end
  press(key)
end
input('/','indent.shiftwidth')
input('<CR>','3')
input('<CR>','80')
assert(vim.api.nvim_get_current_line():find('3'))
input('<CR>','7')
press('<Esc>')
input('/','cmp.menu')
press('<CR>')
press('*')
local function body() return table.concat(vim.api.nvim_buf_get_lines(0,0,-1,false)," ") end
assert(body():find("缩进宽度") and body():find("自动弹出补全"))
press('G')
assert(vim.api.nvim_get_current_line():find("自动弹出补全"))
press('gg')
assert(vim.api.nvim_get_current_line():find("缩进宽度"))
assert(not vim.uv.fs_stat(s.path))
press('s')
assert(s.get('indent.shiftwidth')==7 and s.get('cmp.menu')==false)
press('r')
press('s')
assert(s.get('indent.shiftwidth')=="auto")
vim.api.nvim_win_close(0,true)
''')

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
local host=vim.uv.os_gethostname()
vim.fn.writefile({host.." "..vim.fn.getpid()},s.path..".lock")
assert(not pcall(s.save,a,b))
vim.fn.writefile({host.." 2147483647"},s.path..".lock")
local kill=vim.uv.kill
vim.uv.kill=function() return nil,"no such process","ESRCH" end
local guard=s.path..".lock.recover-2147483647"
vim.fn.writefile({},guard)
assert(not pcall(s.save,a,b))
vim.fn.delete(guard)
assert(s.save(a,b)=='saved')
assert(not vim.uv.fs_stat(guard))
vim.uv.kill=kill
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
b['ai.side']='left'
assert(s.save(a,b)=='saved')
assert(first.split.width==1/3 and open().split.width==0.4 and open().layout=='left')
vim.cmd('vnew')
vim.bo.filetype='sidekick_terminal'
assert(open().layout=='left')
assert(s.save(b,a)=='saved')
assert(open().layout=='bottom')
''')
