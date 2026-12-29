"""Run with installed WindVim plugins: uv run --with pynvim python tests/check_completion.py."""
import os
from pathlib import Path
import shutil
import tempfile
import time

import pynvim


def wait_for(predicate, message):
    deadline = time.monotonic() + 3
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.02)
    raise AssertionError(message)


root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    config = Path(tmp) / "windvim"
    config.mkdir()
    for name in ("lua", "local-plugins"):
        shutil.copytree(root / name, config / name)
    for name in ("init.lua", "lazyvim.json", "lazy-lock.json"):
        shutil.copy(root / name, config)
    os.environ.update(XDG_CONFIG_HOME=tmp, XDG_STATE_HOME=str(Path(tmp) / "state"), NVIM_APPNAME="windvim")
    disable_checker = ('lua vim.api.nvim_create_autocmd("User", {pattern="LazyDone", once=true, '
                       'callback=function() require("lazy.core.config").options.checker.enabled=false end})')
    nvim = pynvim.attach("child", argv=["nvim", "--embed", "-i", "NONE", "--cmd", disable_checker])
    nvim.ui_attach(110, 34, rgb=True)
    try:
        time.sleep(0.35)
        sample = Path(tmp) / "sample.lua"
        sample.write_text("local n = 1\n")
        nvim.command("edit " + nvim.funcs.fnameescape(str(sample)))
        time.sleep(0.4)
        # A new LazyVim NEWS.md may have opened over the sample during startup.
        if Path(nvim.current.buffer.name).name == "NEWS.md":
            nvim.command("close")
        assert Path(nvim.current.buffer.name).resolve() == sample.resolve()
        nvim.command("set background=light")
        nvim.input("o")
        wait_for(lambda: nvim.funcs.mode() == "i", "insert mode unavailable")
        nvim.input("w")
        time.sleep(0.15)
        nvim.input("h")
        wait_for(lambda: nvim.exec_lua("local b=require('blink.cmp'); return b.is_menu_visible() "
                                       "and (b.get_selected_item() or {}).label == 'while'"), "while not selected")
        nvim.input("<Tab>")
        wait_for(lambda: nvim.current.buffer[1] == "while true do", "Tab did not accept the selected snippet")
        wait_for(lambda: nvim.funcs.mode() == "s", "snippet placeholder not selected")
        nvim.input("<Tab>")
        wait_for(lambda: nvim.current.window.cursor[0] == 3, "Tab did not advance the snippet")
        nvim.input("<Esc>Go")
        wait_for(lambda: nvim.funcs.mode() == "i" and nvim.current.window.cursor[0] == 5, "new line unavailable")
        nvim.input("<Tab>")
        wait_for(lambda: nvim.current.line.isspace(), "plain Tab did not indent")
        nvim.input("<Esc>:")
        wait_for(lambda: nvim.exec_lua("return vim.g.ui_cmdline_pos ~= nil"), "Noice command line unavailable")
        nvim.input("e")
        wait_for(lambda: nvim.exec_lua("""
            local menu = require("blink.cmp.completion.windows.menu")
            local pos = vim.g.ui_cmdline_pos
            return pos and require("blink.cmp").is_menu_visible()
                and vim.api.nvim_win_get_position(menu.win.id)[1] > pos[1]
        """), "completion menu did not open below the command line")
        nvim.input("<Esc>")
        wait_for(lambda: nvim.funcs.mode() == "n", "command line did not close")
        for background in ("dark", "light", "dark"):
            nvim.command("set background=" + background)
            time.sleep(0.2)
            light = background == "light"
            assert nvim.vars["colors_name"] == ("catppuccin-latte" if light else "catppuccin-mocha")
            base = 0xeff1f5 if light else 0x1e1e2f
            for name in ("Normal", "NormalNC", "NormalFloat", "FloatBorder", "BufferLineBufferSelected",
                         "BlinkCmpMenu", "BlinkCmpDoc"):
                hl = nvim.api.get_hl(0, {"name": name, "link": False})
                assert hl.get("bg") == base, (name, hl)
            nvim.input(":e")
            wait_for(lambda: nvim.exec_lua("return require('blink.cmp').is_menu_visible()"),
                     "completion unavailable after switching to " + background)
            menu = nvim.api.get_hl(0, {"name": "BlinkCmpMenu", "link": False})
            assert menu.get("bg") == base, menu
            nvim.input("<Esc>")
            wait_for(lambda: nvim.funcs.mode() == "n", "command line did not close")
        messages = nvim.command_output("messages")
        assert "cmdline_position Unexpected field" not in " ".join(messages.split()), messages
        print("PASS: Latte Tab completion, Noice placement and live Mocha/Latte switching")
    finally:
        try:
            nvim.command("qa!")
        except EOFError:
            pass
        nvim.close()
