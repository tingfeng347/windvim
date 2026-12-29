"""macOS regression check using a separate Kitty window and actual WindowServer pixels.

Run with uv run --with pynvim --with pillow python tests/check_kitty_transparency.py
Requires the installed WindVim plugins and screen recording permission.
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import uuid

from PIL import Image
import pynvim


ROOT = Path(__file__).resolve().parents[1]
TITLE = "WindVim-" + uuid.uuid4().hex
# Only capture our dedicated window, never the desktop or the user's terminal.
FIND_WINDOW = """
import CoreGraphics
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0) as! [[String:Any]]
for w in windows where w["kCGWindowName"] as? String == "%s" && w["kCGWindowOwnerName"] as? String == "kitty" {
    print(w["kCGWindowNumber"]!)
}
""" % TITLE

# Query Kitty after the TUI exits. A stale light background would affect the shell.
AFTER_EXIT = r"""
import os, select, termios, tty, time, sys
fd=0
saved=termios.tcgetattr(fd)
try:
    tty.setraw(fd)
    os.write(1,b'\033]21;background=?;foreground=?;cursor=?;cursor_text=?\007')
    data=b''
    deadline=time.monotonic()+2
    while time.monotonic()<deadline and select.select([fd],[],[],.5)[0]:
        data+=os.read(fd,512)
        if b'\033\\' in data or b'\007' in data: break
    with open(sys.argv[1],'wb') as f: f.write(data)
finally:
    termios.tcsetattr(fd,termios.TCSANOW,saved)
"""


def wait(predicate, seconds=6):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if predicate():
            return
        time.sleep(.05)
    raise AssertionError('Timed out waiting for Kitty or WindVim')


def luminance(rgb):
    def linear(v):
        c = v / 255
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return sum(linear(v) * w for v, w in zip(rgb, (.2126, .7152, .0722)))


def check_pixels(n, window, path):
    # Sample full strokes of the theme names below the highlighted row.
    time.sleep(.35)
    subprocess.run(['screencapture', '-x', '-o', '-l', window, str(path)], check=True)
    with Image.open(path) as image:
        w, h = image.size
        area = image.crop((int(.275*w), int(.35*h), int(.46*w), int(.56*h))).convert('RGB')
        colors = sorted(area.getcolors(area.width * area.height), reverse=True)
    bg = colors[0][1]
    fg = n.api.get_hl(0, {'name': 'Normal', 'link': False})['fg']
    target = tuple((fg >> shift) & 255 for shift in (16, 8, 0))
    ink = min((rgb for count, rgb in colors if count >= 4), key=lambda rgb: sum(abs(a-b) for a,b in zip(rgb,target)))
    assert max(abs(a-b) for a,b in zip(ink,target)) < 25, (ink, target)
    dark, light = sorted([luminance(ink), luminance(bg)])
    ratio = (light+.05)/(dark+.05)
    print(f'{n.vars["colors_name"]}  ink={ink}  background={bg}  contrast={ratio:.2f}', flush=True)
    assert ratio >= 4.5, "Theme list is unreadable on the actual terminal surface"
    assert 'bg' not in n.api.get_hl(0, {'name': 'Normal', 'link': False}), 'Unexpected solid fill'


def colors(n):
    return n.exec_lua(r"""
      local reply
      local id=vim.api.nvim_create_autocmd("TermResponse",{callback=function(ev)
        if ev.data.sequence:find("21;background=",1,true) then reply=ev.data.sequence end
      end})
      vim.api.nvim_ui_send("\027]21;background=?;foreground=?;cursor=?;cursor_text=?\007")
      vim.wait(1500,function() return reply~=nil end)
      vim.api.nvim_del_autocmd(id)
      return assert(reply,"Kitty color query failed")
    """)


def run(tmp):
    socket = tmp / 'n.sock'
    config = tmp / 'config' / 'windvim'
    config.mkdir(parents=True)
    for name in ('lua', 'local-plugins'):
        shutil.copytree(ROOT / name, config / name)
    for name in ('init.lua', 'lazy-lock.json', 'lazyvim.json'):
        shutil.copy(ROOT / name, config)
    after = tmp / 'after'
    checker = ('lua vim.api.nvim_create_autocmd("User",{pattern="LazyDone",once=true,'
               'callback=function() require("lazy.core.config").options.checker.enabled=false end})')
    proc = subprocess.Popen([
        'kitty', '--title', TITLE, '-o', 'macos_quit_when_last_window_closed=yes', '-o', 'remember_window_size=no', '-o', 'initial_window_width=136c',
        '-o', 'initial_window_height=39c', '-o', 'background=#101014', '-o', 'background_opacity=0.86',
        '/usr/bin/env', 'NVIM_APPNAME=windvim', f'XDG_CONFIG_HOME={config.parent}', f'XDG_STATE_HOME={tmp}/state',
        '/bin/sh', '-c', '"$1" --listen "$2" -i NONE --cmd "$3"; exec "$4" -c "$5" "$6"', 'check',
        shutil.which('nvim'), str(socket), checker, sys.executable, AFTER_EXIT, str(after)
    ], cwd=ROOT)
    n = None
    try:
        wait(socket.exists)
        n = pynvim.attach('socket', path=str(socket))
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
        win = subprocess.check_output(['swift', '-e', FIND_WINDOW], text=True).strip()
        assert win.isdigit(), 'Could not identify the dedicated Kitty window'
        original = colors(n)
        assert 'background=rgb:10/10/14' in original, original
        n.input(' uC')
        wait(lambda: n.current.buffer.options['filetype'] == 'windvim-settings')
        for key, name in [('j','latte'), ('j','mocha'), ('k','latte')]:
            n.input(key)
            wait(lambda: n.vars['colors_name'] == 'catppuccin-' + name)
            # Confirm terminal-side state before measuring the displayed frame.
            if name == 'mocha':
                assert colors(n) == original
            else:
                assert 'background=rgb:ef/f1/f5' in colors(n)
            check_pixels(n, win, tmp/'shot.png')
        n.input('<Esc>')
        wait(lambda: n.vars['colors_name'] == 'catppuccin-mocha')
        assert colors(n) == original
        # Select Latte, explicitly disable transparency and reset the draft.
        n.input('<CR>j<CR>j<CR>k<CR>')
        wait(lambda: n.api.get_hl(0, {'name': 'Normal', 'link': False}).get('bg') == 0xeff1f5)
        assert colors(n) == original
        n.input('r')
        wait(lambda: 'bg' not in n.api.get_hl(0, {'name': 'Normal', 'link': False}))
        assert 'cursor_text=rgb:ef/f1/f5' in colors(n)
        n.input('krq')
        wait(lambda: n.current.buffer.options['filetype'] == 'snacks_dashboard')
        assert colors(n) == original
        n.input(' ub')
        wait(lambda: n.vars['colors_name'] == 'catppuccin-latte')
        assert 'background=rgb:ef/f1/f5' in colors(n)
    finally:
        if n:
            try:
                n.command('qa!')
            except EOFError:
                pass
            n.close()
        try:
            proc.wait(timeout=4)
        except subprocess.TimeoutExpired:
            proc.terminate()
            proc.wait(timeout=4)
    assert original.encode() in after.read_bytes(), 'Kitty colors not restored on exit'
    print('PASS: Kitty pixels, preview, rollback, background toggle and exit')


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(prefix='wv-', dir='/tmp') as d:
        run(Path(d))
