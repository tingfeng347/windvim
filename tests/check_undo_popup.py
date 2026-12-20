"""Run with installed WindVim plugins: uv run --with pynvim python tests/check_undo_popup.py."""
import os
from pathlib import Path
import shutil
import tempfile
import time

import pynvim


def frames(nvim):
    # Preserve every UI flush. Sampling screenstring after the event misses
    # the one-frame overlap between the move and resize.
    nvim.exec_lua('vim.rpcnotify(..., "done")', nvim.channel_id)
    rows = [[" "] * 90 for _ in range(24)]
    while True:
        _, event, args = nvim.next_message()
        if event == "done":
            return
        if event != "redraw":
            continue
        for kind, *updates in args:
            if kind == "grid_line":
                for grid, row, col, cells, *_ in updates:
                    if grid != 1:
                        continue
                    for cell in cells:
                        count = cell[2] if len(cell) > 2 else 1
                        rows[row][col:col + count] = [cell[0]] * count
                        col += count
            elif kind == "flush":
                yield ["".join(row) for row in rows]


def check(nvim):
    nvim.ui_attach(90, 24, rgb=True, ext_linegrid=True)
    time.sleep(0.4)
    nvim.command("enew!")
    nvim.current.buffer[:] = ["abc"] * 6
    for char in "123":
        nvim.input("GA" + char + "<Esc>")
        time.sleep(0.15)
    time.sleep(0.4)
    for _ in range(3):
        nvim.input("u")
        time.sleep(0.18)
    time.sleep(2.5)
    counts = []
    for rows in frames(nvim):
        count = sum("before #" in row for row in rows)
        if count or counts:
            counts.append(count)
            assert "before #" not in rows[-1], f"undo popup covered statusline: {rows[-1]}"
    assert counts and max(counts) == 3 and counts[-1] == 0, counts
    print("PASS: three undo messages expired without covering the statusline")


root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    config = Path(tmp) / "windvim"
    config.mkdir()
    for name in ("lua", "local-plugins"):
        shutil.copytree(root / name, config / name)
    for name in ("init.lua", "lazyvim.json", "lazy-lock.json"):
        shutil.copy(root / name, config)
    os.environ.update(XDG_CONFIG_HOME=tmp, NVIM_APPNAME="windvim", LC_MESSAGES="C")
    disable = ('lua vim.api.nvim_create_autocmd("User", {pattern="LazyDone", once=true, '
               'callback=function() require("lazy.core.config").options.checker.enabled=false end})')
    nvim = pynvim.attach("child", argv=["nvim", "--embed", "-i", "NONE", "--cmd", disable])
    try:
        check(nvim)
    finally:
        try:
            nvim.command("qa!")
        except EOFError:
            pass
        nvim.close()
