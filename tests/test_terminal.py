"""Real Snacks/Neovim PTY key test: uv run --with pynvim python tests/test_terminal.py."""

import os
from pathlib import Path
import shutil
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

try:
    import pynvim
except ImportError:
    pynvim = None


ROOT = Path(__file__).resolve().parents[1]
NVIM = os.environ.get("NVIM_BIN", "nvim")
DATA = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))


def plugin_path(name, variable):
    return next((p for p in [Path(os.environ.get(variable, "/nonexistent")),
                            *(DATA / app / "lazy" / name
                              for app in ("windvim", "lazyvim", "nvim"))]
                 if (p / "lua").is_dir()), None)


SNACKS = plugin_path("snacks.nvim", "WINDVIM_TEST_SNACKS")
LAZYVIM = plugin_path("LazyVim", "WINDVIM_TEST_LAZYVIM")


@unittest.skipUnless(os.name != "nt" and pynvim and SNACKS and LAZYVIM and shutil.which(NVIM),
                     "requires pynvim, Neovim, Snacks and LazyVim plugin checkouts")
class TerminalTest(unittest.TestCase):
    def wait_for(self, predicate, message):
        deadline = time.monotonic() + 3
        while time.monotonic() < deadline:
            if predicate():
                return
            time.sleep(0.01)
        self.fail(message)

    def test_float_keeps_escape_for_cli_and_hides_without_interrupting(self):
        with tempfile.TemporaryDirectory(prefix="windvim-terminal-") as tmp:
            base = Path(tmp)
            output = base / "input.bin"
            recorder = base / "recorder.py"
            recorder.write_text('''import os, sys, tty
tty.setraw(0)
with open(sys.argv[1], "wb", buffering=0) as output:
    while True:
        data = os.read(0, 1024)
        if not data:
            break
        output.write(data)
''')
            with patch.dict(os.environ, {
                "XDG_CONFIG_HOME": str(base / "config"), "XDG_DATA_HOME": str(base / "data"),
                "XDG_STATE_HOME": str(base / "state"), "XDG_CACHE_HOME": str(base / "cache"),
            }):
                nvim = pynvim.attach("child", argv=[NVIM, "--embed", "--headless", "--clean", "-i", "NONE"])
            try:
                nvim.ui_attach(140, 40, rgb=True)
                nvim.exec_lua('''
local root, snacks, lazyvim, python, recorder, output = ...
vim.cmd.cd(root)
package.path = root .. "/lua/?.lua;" .. package.path
vim.opt.rtp:prepend(snacks)
LazyVim = { root = function() return root end }
-- Use LazyVim's actual terminal bindings, including Ctrl+/ and Ctrl+_.
local upstream = dofile(lazyvim .. "/lua/lazyvim/plugins/util.lua")
upstream[1].opts.terminal.shell = { python, recorder, output }
require("snacks").setup({ terminal = upstream[1].opts.terminal })
local spec = dofile(root .. "/lua/plugins/terminal.lua")
OpenFloat = spec[1].keys[1][2]
OpenFloat()
TestTerm = assert(Snacks.terminal.list()[1])
TestJob = vim.b[TestTerm.buf].terminal_job_id
assert(TestTerm:is_floating(), "<Space>tp must open a float")
''', str(ROOT), str(SNACKS), str(LAZYVIM), sys.executable, str(recorder), str(output))
                self.wait_for(lambda: output.exists() and nvim.eval("mode()") == "t",
                              "PTY reader did not start in terminal mode")
                original_buf = nvim.current.buffer.number

                def hide_and_reopen(key):
                    before = output.read_bytes()
                    nvim.input(key)
                    self.wait_for(lambda: not nvim.exec_lua("return TestTerm:win_valid()"),
                                  f"{key} did not hide the float")
                    self.assertEqual(nvim.exec_lua("return vim.fn.jobwait({ TestJob }, 0)[1]"), -1)
                    self.assertEqual(output.read_bytes(), before, "hiding sent input to the CLI")
                    nvim.exec_lua("OpenFloat()")
                    self.wait_for(lambda: nvim.eval("mode()") == "t", "reopen did not restore terminal input")
                    self.assertEqual(nvim.current.buffer.number, original_buf)
                    self.assertEqual(nvim.exec_lua("return vim.b[TestTerm.buf].terminal_job_id"),
                                     nvim.exec_lua("return TestJob"))

                hide_and_reopen("<C-/>")
                hide_and_reopen("<C-_>")
                self.assertEqual(output.read_bytes(), b"", "hide/reopen sent input to the CLI")
                nvim.input("<Esc>")
                self.wait_for(lambda: output.read_bytes() == b"\x1b", "single Esc did not reach the CLI")
                self.assertEqual(nvim.eval("mode()"), "t")
                # Let the single-Esc timer expire before testing a rapid double Esc.
                time.sleep(0.25)
                nvim.input("<Esc><Esc>")
                self.wait_for(lambda: len(output.read_bytes()) >= 3 or nvim.eval("mode()") == "n",
                              "double Esc was not processed")
                self.assertEqual(output.read_bytes(), b"\x1b\x1b\x1b", "double Esc was intercepted")
                self.assertEqual(nvim.eval("mode()"), "t", "double Esc left terminal mode")
                nvim.input("<C-\\><C-n>")
                self.wait_for(lambda: nvim.eval("mode()") == "n", "native terminal escape did not work")
                nvim.input("q")
                self.wait_for(lambda: not nvim.exec_lua("return TestTerm:win_valid()"),
                              "q in normal mode did not hide the float")
                self.assertEqual(output.read_bytes(), b"\x1b\x1b\x1b", "leaving terminal mode sent CLI input")
                self.assertEqual(nvim.exec_lua("return vim.fn.jobwait({ TestJob }, 0)[1]"), -1)
            finally:
                try:
                    nvim.command("qa!")
                except (EOFError, OSError):
                    pass
                nvim.close()


if __name__ == "__main__":
    unittest.main()
