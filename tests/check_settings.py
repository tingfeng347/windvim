"""Run with uv run --with pynvim python tests/check_settings.py after installing WindVim."""
import json
import os
from pathlib import Path
import shutil
import tempfile
import time

import pynvim


def wait(predicate):
    deadline = time.monotonic() + 5
    while not predicate():
        if time.monotonic() >= deadline:
            raise AssertionError((n.current.buffer.name, n.current.buffer[:14], n.vvars['errmsg']))
        time.sleep(.04)


def keys(seq):
    n.input(seq)
    time.sleep(.16)


def text():
    return '\n'.join(n.current.buffer[:])


def start():
    global n
    n = pynvim.attach('child', argv=[os.environ.get('NVIM_BIN', 'nvim'), '--embed', '-i', 'NONE',
        '--cmd', 'set background=dark',
        '--cmd', 'lua _G.original_cursor_api = vim.api.nvim_win_set_cursor',
        '--cmd', 'lua vim.api.nvim_create_autocmd("User",{pattern="LazyDone",once=true,callback=function() require("lazy.core.config").options.checker.enabled=false end})'])
    n.ui_attach(110, 38, rgb=True)
    time.sleep(.7)
    if n.current.buffer.name.endswith('NEWS.md'):
        n.command('close')
    wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
    assert n.exec_lua('return vim.api.nvim_win_set_cursor == _G.original_cursor_api')
    n.command("let v:errmsg=''")


def close():
    try:
        n.command('qa!')
    except EOFError:
        pass
    n.close()


with tempfile.TemporaryDirectory() as tmp:
    root = Path(__file__).resolve().parents[1]
    config = Path(tmp) / 'windvim'
    config.mkdir()
    for name in ('lua', 'local-plugins'):
        shutil.copytree(root / name, config / name)
    for name in ('init.lua', 'lazyvim.json', 'lazy-lock.json'):
        shutil.copy(root / name, config)
    os.environ.update(NVIM_APPNAME='windvim', XDG_CONFIG_HOME=tmp, XDG_STATE_HOME=str(Path(tmp) / 'state'))
    os.environ.pop('LAZYVIM_LANGUAGE', None)
    start()
    try:
        path = Path(n.exec_lua('return require("windvim.settings.store").path'))
        keys('w')
        wait(lambda: '偏好设置' in text())
        center = n.current.window.handle
        assert '插件维护' in text() and '外观与主题' in text()
        assert '按 d 检查' in text()
        keys('d')
        wait(lambda: '正在检查' not in text() and '按 d 检查' not in text())
        keys('<Left><Right>')
        assert n.current.window.handle == center and '更新插件' in text()
        keys('s')
        wait(lambda: '颜色主题' in text())
        keys('<CR>j')
        wait(lambda: n.options['background'] == 'light')
        keys('<Left><Right>')
        wait(lambda: n.options['background'] == 'dark')
        assert '未保存' not in text() and '← → 跳转' in text()
        assert n.current.window.handle == center
        def click(label, column):
            line = next(i for i, row in enumerate(n.current.buffer[:]) if label in row)
            top, left = n.api.win_get_position(0)
            n.api.input_mouse('left', 'press', '', 0, top + line + 1, left + column)
            n.api.input_mouse('left', 'release', '', 0, top + line + 1, left + column)
            time.sleep(.12)

        click('输入与补全', 5)
        wait(lambda: '自动弹出补全' in text())
        click('自动弹出补全', 26)
        wait(lambda: '未保存' in text() and '○ 关' in text())
        keys('r')
        click('外观与主题', 5)
        keys('l')
        keys('<CR>j<CR>')
        wait(lambda: n.options['background'] == 'light')
        assert not path.exists()
        keys('m')
        wait(lambda: '更新插件' in text())
        keys('m')
        assert '未保存' in text() and n.current.window.handle == center
        keys('q')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_picker_input')
        keys('<Down><CR>')
        wait(lambda: n.options['background'] == 'dark' and n.current.buffer.options['filetype'] == 'snacks_dashboard')
        assert not path.exists()
        n.command('WindVimSettings')
        keys('<CR>j<CR>')
        assert n.options['background'] == 'light'
        def surface(group):
            return n.api.get_hl(0, {'name': group, 'link': False}).get('bg')
        for name in ('Normal', 'NormalFloat', 'SnacksDashboardNormal', 'BlinkCmpMenu'):
            assert surface(name) == 0xeff1f5, (name, surface(name))
        assert surface('Pmenu') == 0xeff1f5 and surface('Visual') is not None
        native_windows = os.name == 'nt' or bool(os.environ.get('WT_SESSION'))
        if native_windows:
            assert '透明背景' not in text()
        else:
            assert '透明背景' in text() and 'Kitty 透明背景' not in text()
            keys('j<CR>k<CR>')
            wait(lambda: surface('Normal') == surface('NormalFloat') == 0xeff1f5)
            keys('<CR>k<CR>')
            assert surface('Normal') == surface('NormalFloat') == 0xeff1f5
        n.command('close!')
        assert n.options['background'] == 'dark' and not path.exists()
        n.command('WindVimSettings')
        keys('<CR>j<CR>' + ('j' if native_windows else 'jj') + '<CR>j<CR><Tab>j<CR><CR>s')
        wait(lambda: 'Settings' in text())
        n.ui_try_resize(60, 18)
        wait(lambda: n.current.window.width == 48)
        keys('/')
        wait(lambda: n.funcs.mode() == 'i')
        keys('终端<CR>')
        wait(lambda: 'Floating terminal' in text())
        keys('<CR>j<CR>s')
        data = json.loads(path.read_text())['overrides']
        assert data == {'appearance.theme': 'light', 'appearance.animation': False, 'terminal.size': 70}, data
        keys('<Esc>q')
        assert not n.vvars['errmsg'], n.vvars['errmsg']
    finally:
        close()
    start()
    try:
        assert n.vars['colors_name'] == 'catppuccin-latte'
        keys('w')
        wait(lambda: 'Maintenance' in text())
        keys('l')
        wait(lambda: n.current.buffer.options['filetype'] == 'lazy')
        assert all(w.buffer.options['filetype'] != 'lazy_backdrop' for w in n.windows)
        bg = lambda name: n.api.get_hl(0, {'name': name, 'link': False}).get('bg')
        assert bg('LazyNormal') == bg('FloatBorder') == bg('Normal') == 0xeff1f5
        keys('q')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
        for group in ('NoiceCmdlinePopup', 'NoiceCmdlinePopupBorderCmdline', 'NoiceCmdlinePopupBorderSearch',
                      'NoiceConfirm', 'NoiceConfirmBorder', 'NoicePopupmenu', 'NoicePopupmenuBorder'):
            assert bg(group) == bg('Normal'), group
        n.command('Mason')
        wait(lambda: n.current.buffer.options['filetype'] == 'mason')
        assert all(w.buffer.options['filetype'] != 'mason_backdrop' for w in n.windows)
        assert bg('MasonNormal') == bg('FloatTitle') == bg('Normal')
        keys('q')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
        n.exec_lua('vim.ui.input({prompt="WindVim"}, function() end)')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_input')
        assert bg('SnacksInputNormal') == bg('SnacksInputTitle') == bg('SnacksInputBorder') == bg('Normal')
        keys('<CR>')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
        n.command('WindVimSettings')
        assert 'Settings' in text()
        keys('<Tab>jjj<CR><CR>j<CR>j<CR>j<CR>sq')
        sample = Path(tmp) / 'settings-sample.lua'
        sample.write_text('hello\n')
        n.command('edit ' + n.funcs.fnameescape(str(sample)))
        wait(lambda: n.current.window.options['wrap'] and not n.current.window.options['relativenumber'])
        # The wide picker uses a different layout from the narrow one.
        n.ui_try_resize(158, 38)
        wait(lambda: n.options['columns'] == 158)
        keys(' ')
        def split_label():
            return next((line for win in n.windows if win.buffer.options['filetype'] == 'wk'
                         for line in win.buffer[:] if 'Split Window Right' in line), '')
        wait(split_label)
        assert split_label().lstrip().startswith('|'), split_label()
        assert bg('WhichKeyTitle') == bg('WhichKeyBorder') == bg('Normal')
        keys('|')
        wait(lambda: len([w for w in n.windows if not n.api.win_get_config(w)['relative']]) == 2)
        n.command('close')
        keys(' ff')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_picker_input')
        assert all(w.buffer.options['filetype'] != 'snacks_win_backdrop' for w in n.windows)
        assert bg('SnacksTitle') == bg('SnacksPickerBoxBorder') == bg('SnacksPickerPreviewTitle') == bg('Normal')
        keys('<Esc><Esc>')
        wait(lambda: Path(n.current.buffer.name).resolve() == sample.resolve())
        n.ui_try_resize(110, 38)
        wait(lambda: n.options['columns'] == 110)
        keys(' tp')
        wait(lambda: n.current.buffer.options['buftype'] == 'terminal')
        assert all(w.buffer.options['filetype'] != 'snacks_win_backdrop' for w in n.windows)
        assert bg('SnacksNormal') == bg('FloatBorder') == bg('Normal')
        for index in (2, 6, 10, 14):
            assert n.current.buffer.vars.get(f'terminal_color_{index}')
        assert abs(n.current.window.width - 110 * .70) <= 3, n.current.window.width
        n.command('stopinsert')
        n.command('WindVimSettings')
        keys('R')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_picker_input')
        keys('<Down><CR>')
        wait(lambda: 'unsaved' in text())
        keys('s')
        wait(lambda: '偏好设置' in text())
        assert json.loads(path.read_text())["overrides"] == {}, path.read_text()
        assert n.options['background'] == 'dark'
        assert not n.vvars['errmsg'], n.vvars['errmsg']
        keys('q')
        n.command('stopinsert')
        n.command('enew')
        keys(' uC')
        wait(lambda: '搜索配色' in text())
        assert n.vars['colors_name']=='catppuccin-mocha'
        keys('/')
        wait(lambda: n.funcs.mode()=='i')
        keys('frappe<CR>')
        wait(lambda: n.vars['colors_name']=='catppuccin-frappe')
        keys('<Esc>')
        wait(lambda: n.vars['colors_name']=='catppuccin-mocha')
        assert json.loads(path.read_text())['overrides']=={}
        keys('<CR>jjj<CR>')
        assert '未保存' in text()
        keys('s')
        assert json.loads(path.read_text())['overrides']['appearance.theme']=='scheme:catppuccin-frappe'
    finally:
        close()
    start()
    try:
        assert n.vars['colors_name']=='catppuccin-frappe'
        keys(' uC')
        wait(lambda: '搜索配色' in text())
        keys('j')
        wait(lambda: n.vars['colors_name']=='catppuccin-macchiato')
        n.command('close!')
        assert n.vars['colors_name']=='catppuccin-frappe'
        n.command('edit lua/config/keymaps.lua')
        wait(lambda: n.exec_lua("""
            local mode = vim.api.nvim_get_hl(0, {name="lualine_a_normal", link=false})
            return mode.fg == 0x292c3c and mode.bg == 0x8caaee
        """))
        for scheme, surface in [('catppuccin-frappe', 0x303446), ('catppuccin-macchiato', 0x24273a),
                                ('tokyonight-night', 0x1a1b26)]:
            n.exec_lua('require("windvim.settings.store").preview = true')
            n.command('colorscheme ' + scheme)
            time.sleep(.25)
            assert bg('Normal') == surface and bg('lualine_a_normal') is not None, scheme
            assert not n.exec_lua('return require("windvim.palette").get().transparent')
        n.command('colorscheme catppuccin-latte')
        assert bg('Normal') == 0xeff1f5
        print('PASS: native themes retain their backgrounds even with transparency enabled')
        print('PASS: theme picker, filtering, preview, rollback and persisted scheme')
        print('PASS: manager, previews, discard, resize, search, language, restart, editor and terminal')
    finally:
        close()

    # Start with non-default preferences in an isolated state. Inspect the merged
    # plugin options, including values that would be lost by Lua's "or" idiom.
    path.write_text(json.dumps({'version': 1, 'overrides': {
        'ui.tabs': 0, 'ui.status': 0, 'ui.crumbs': True, 'ui.indent': False, 'ui.scroll': False,
        'home.keys': 'compact', 'home.logo': False, 'home.stats': False, 'editor.column': 88,
        'editor.scrolloff': 9, 'indent.shiftwidth': 6, 'search.wrapscan': False,
        'git.delete': '_', 'git.delay': 888, 'cmp.menu': False, 'cmp.pairs': False,
        'cmp.tab': False, 'cmp.docs': False, 'cmp.delay': 99, 'ai.copilot': False,
        'diag.virtual_text': False, 'diag.level': 'WARN', 'md.heading': 'full',
        'md.pipe_table': False, 'md.source': False, 'notify.timeout': 6000,
        'notify.cmdline': 'cmdline', 'notify.delay': 700, 'terminal.height': 35,
        'terminal.cwd': 'cwd',
    }}))
    start()
    try:
        n.exec_lua("""
          local function opts(name)
            return require('lazy.core.plugin').values(require('lazy.core.config').plugins[name],'opts',false)
          end
          local snacks=opts('snacks.nvim')
          assert(#snacks.dashboard.preset.keys==5 and #snacks.dashboard.sections==3)
          assert(snacks.notifier.timeout==6000 and not snacks.indent.enabled and not snacks.scroll.enabled)
          local c=opts('blink.cmp')
          assert(c.completion.menu.auto_show==false and c.completion.menu.auto_show_delay_ms==99)
          assert(c.completion.documentation.auto_show==false and c.keymap['<Tab>'][1]=='snippet_forward')
          assert(not vim.tbl_contains(c.sources.default,'copilot'))
          local md=opts('render-markdown.nvim')
          assert(md.heading.width=='full' and md.pipe_table.enabled==false and vim.tbl_contains(md.render_modes,'i'))
          local git=opts('gitsigns.nvim')
          assert(git.signs.delete.text=='_' and git.current_line_blame_opts.delay==888)
          local diag=opts('nvim-lspconfig').diagnostics
          assert(diag.virtual_text==false and diag.signs.severity.min==vim.diagnostic.severity.WARN)
          assert(opts('noice.nvim').cmdline.view=='cmdline' and opts('which-key.nvim').delay==700)
          assert(vim.g.dropbar_enabled and vim.g.minipairs_disable and not vim.o.wrapscan)
          assert(require('windvim.settings.runtime').terminal(true).win.height==0.35)
        """)
        n.command('enew')
        wait(lambda: n.options['laststatus'] == 0 and n.options['showtabline'] == 0)
        assert n.current.window.options['colorcolumn'] == '88'
        assert n.current.buffer.options['shiftwidth'] == 6
        assert not n.vvars['errmsg'], n.vvars['errmsg']
        print('PASS: dashboard, native options, completion, diagnostics, Git, Markdown and notifications')
    finally:
        close()
