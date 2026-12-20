"""Native context menus must cover the editor beneath them."""

from pathlib import Path
import os
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
NVIM = shutil.which(os.environ.get("NVIM_BIN", "nvim")) or "nvim"


@unittest.skipUnless(shutil.which(NVIM), "Neovim is required")
class PopupTest(unittest.TestCase):
    def test_native_popup_stays_opaque_after_theme_and_window_events(self):
        script = r'''
vim.o.pumblend = 10 -- LazyVim's default
local labels = {
  BlinkCmpLabelMatch = "PmenuMatch",
  BlinkCmpLabelDetail = "PmenuExtra",
  BlinkCmpLabelDescription = "PmenuExtra",
  BlinkCmpSource = "PmenuExtra",
}
local function link_labels()
  for name, target in pairs(labels) do
    vim.api.nvim_set_hl(0, name, { link = target })
  end
end
link_labels()
dofile("lua/plugins/transparent.lua")
local function check()
  local menu = vim.api.nvim_get_hl(0, { name = "Pmenu", link = false })
  assert(menu.bg, "Pmenu has no background: editor text bleeds through the context menu")
  assert(vim.o.pumblend == 0, "pumblend blends editor text into the context menu")
  for _, name in ipairs({"Pmenu", "PmenuSel", "PmenuKind", "PmenuKindSel",
    "PmenuExtra", "PmenuExtraSel", "PmenuSbar", "PmenuThumb", "PmenuBorder"}) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    assert(hl.bg and (hl.blend or 0) == 0, name .. " must have an opaque surface")
  end
  assert(not vim.api.nvim_get_hl(0, {name="Normal", link=false}).bg,
    "editor background must remain transparent")
  for _, name in ipairs({"BlinkCmpMenu", "BlinkCmpDoc", "BlinkCmpMenuBorder", "BlinkCmpDocBorder"}) do
    assert(not vim.api.nvim_get_hl(0, {name=name, link=false}).bg, name .. " must stay transparent")
  end
  for name, target in pairs(labels) do
    assert(not vim.api.nvim_get_hl(0, {name=name, link=false}).bg, name .. " must inherit the row background")
    assert(vim.api.nvim_get_hl(0, {name=target, link=false}).bg, target .. " must stay opaque")
  end
  assert(vim.api.nvim_get_hl(0, {name="BlinkCmpMenuSelection", link=false}).bg == 0x45475B)
end
check()
for _, theme in ipairs({"habamax", "default"}) do
  vim.cmd.colorscheme(theme)
  check()
end
link_labels()
vim.api.nvim_exec_autocmds("User", { pattern = "BlinkCmpMenuOpen" })
check()
vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
vim.api.nvim_exec_autocmds("WinNew", {})
vim.wait(100, function() return false end)
check()
local getcompletion, scans = vim.fn.getcompletion, 0
vim.fn.getcompletion = function(prefix, ...)
  if prefix == "lualine_" then scans = scans + 1 end
  return getcompletion(prefix, ...)
end
for _ = 1, 4 do vim.api.nvim_exec_autocmds("WinNew", {}) end
vim.wait(30, function() return false end)
assert(scans == 1, "expected a single transparency refresh, got " .. scans)
for _, event in ipairs({"BufEnter", "WinEnter", "VimResized"}) do
  vim.api.nvim_exec_autocmds(event, {})
end
vim.wait(150, function() return false end)
assert(scans == 2, "expected one additional statusline scan, got " .. scans)
vim.fn.getcompletion = getcompletion
check()
print("PASS: context menu opaque after theme/window events; editor and Blink remain transparent")
'''
        with tempfile.TemporaryDirectory(prefix="windvim-popup-") as tmp:
            path = Path(tmp) / "check.lua"
            path.write_text(script)
            result = subprocess.run(
                [NVIM, "--clean", "--headless", "-i", "NONE", "-l", str(path)],
                cwd=ROOT, text=True, capture_output=True, timeout=15,
            )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
