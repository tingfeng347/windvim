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
vim.opt.rtp:prepend(vim.fn.getcwd())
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
-- Exercise the Kitty highlights separately from the real TTY detection and
-- display test in check_kitty_transparency.py.
require("windvim.terminal_background").windows = function() return false end
local kitty = require("windvim.kitty")
assert(not kitty.available())
kitty.available = function() return true end
kitty.setup = function() end
vim.g.colors_name = "catppuccin-mocha"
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
local store = require("windvim.settings.store")
store.preview = true
for _, theme in ipairs({"habamax", "default", "morning"}) do
  vim.cmd("noautocmd colorscheme " .. theme)
  local expected = vim.api.nvim_get_hl(0, {name="Normal",link=false})
  vim.cmd.colorscheme(theme)
  assert(vim.deep_equal(expected, vim.api.nvim_get_hl(0, {name="Normal",link=false})), theme)
  assert(vim.o.pumblend == 10)
  for _, name in ipairs({"BlinkCmpMenu", "FlashLabel", "lualine_a_normal", "FloatBorder"}) do
    vim.api.nvim_set_hl(0, name, {fg=0x292c3c,bg=0x303446})
  end
  vim.api.nvim_exec_autocmds("User", { pattern = "BlinkCmpMenuOpen" })
  vim.api.nvim_exec_autocmds("WinNew", {})
  vim.wait(150, function() return false end)
  for _, name in ipairs({"BlinkCmpMenu", "FlashLabel", "lualine_a_normal", "FloatBorder"}) do
    local h = vim.api.nvim_get_hl(0,{name=name,link=false})
    assert(h.fg == 0x292c3c and h.bg == 0x303446, theme .. " " .. name)
  end
end
store.preview = nil
vim.o.background = "dark"
vim.g.colors_name = "catppuccin-mocha"
vim.api.nvim_exec_autocmds("ColorScheme", {})
link_labels()
vim.api.nvim_exec_autocmds("User", { pattern = "BlinkCmpMenuOpen" })
check()
vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
vim.api.nvim_exec_autocmds("WinNew", {})
vim.wait(100, function() return false end)
check()
-- Transparent mode uses fixed mode labels and leaves arbitrary foregrounds untouched.
for _, name in ipairs({"lualine_a_normal","lualine_a_insert","lualine_z_normal"}) do
  vim.api.nvim_set_hl(0,name,{fg=0x292c3c,bg=0x8caaee,bold=true})
end
vim.api.nvim_set_hl(0,"lualine_b_normal",{fg=0x292c3c,bg=0x303446})
vim.api.nvim_exec_autocmds("ModeChanged", {})
vim.wait(150, function() return false end)
for _, name in ipairs({"lualine_a_normal","lualine_a_insert","lualine_z_normal"}) do
  local h=vim.api.nvim_get_hl(0,{name=name,link=false})
  assert(h.fg and h.fg~=0x292c3c and not h.bg and h.bold, name.." lost contrast or style")
end
assert(vim.api.nvim_get_hl(0,{name="lualine_b_normal"}).fg==0x292c3c)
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
-- A standalone light scheme must retain its own surface, not Latte's.
vim.cmd("noautocmd colorscheme morning")
local native_bg = vim.api.nvim_get_hl(0, {name="Normal",link=false}).bg
vim.cmd("colorscheme morning")
assert(native_bg and vim.api.nvim_get_hl(0, {name="Normal",link=false}).bg == native_bg)
-- Exercise WindVim's fallback palette without an external scheme installed.
vim.g.colors_name = nil
for _, bg in ipairs({"light", "dark", "light"}) do
  vim.g.colors_name = nil
  vim.o.background = bg
  vim.g.colors_name = bg == "light" and "catppuccin-latte" or "catppuccin-mocha"
  vim.api.nvim_exec_autocmds("ColorScheme", {})
  link_labels()
  vim.api.nvim_exec_autocmds("User", {pattern = "BlinkCmpMenuOpen"})
  vim.api.nvim_exec_autocmds("WinNew", {})
  vim.wait(100, function() return false end)
  if bg == "dark" then
    check()
  else
    local function hl(name) return vim.api.nvim_get_hl(0, {name=name, link=false}) end
    local function lum(color)
      local function channel(shift)
        local v = bit.band(bit.rshift(color, shift), 255) / 255
        return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055)^2.4
      end
      return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    end
    local function contrast(name, background)
      local fg, surface = lum(hl(name).fg), lum(background)
      local ratio = (math.max(fg, surface) + 0.05) / (math.min(fg, surface) + 0.05)
      assert(ratio >= 4.5, name .. " contrast " .. ratio)
    end
    -- Measure foreground contrast against a light terminal with Latte's base.
    local base = 0xeff1f5
    assert(not hl("Normal").bg and not hl("BlinkCmpMenu").bg)
    assert(hl("Pmenu").bg == base and hl("Visual").bg == 0xdce0e8)
    local store = require("windvim.settings.store")
    vim.api.nvim_set_hl(0, "lualine_a_normal", {fg=0xe6e9ef, bg=0x1a59d7})
    vim.api.nvim_exec_autocmds("ModeChanged", {})
    vim.wait(150, function() return false end)
    assert(not hl("lualine_a_normal").bg and hl("lualine_a_normal").fg == 0x4c4f69)
    assert(not hl("StatusLine").bg and not hl("Normal").bg and not hl("NormalFloat").bg)
    store.preview = false
    vim.api.nvim_exec_autocmds("ColorScheme", {})
    assert(hl("Normal").bg == base and hl("NormalFloat").bg == base and hl("BlinkCmpMenu").bg == base)
    vim.api.nvim_set_hl(0, "lualine_a_normal", {fg=0xe6e9ef, bg=0x1a59d7})
    vim.api.nvim_exec_autocmds("ModeChanged", {})
    vim.wait(150, function() return false end)
    assert(hl("lualine_a_normal").bg == 0x1a59d7 and hl("lualine_a_normal").fg == 0xe6e9ef)
    store.preview = true
    vim.api.nvim_exec_autocmds("ColorScheme", {})
    assert(not hl("Normal").bg and not hl("NormalFloat").bg and not hl("BlinkCmpMenu").bg)
    vim.api.nvim_exec_autocmds("ModeChanged", {})
    vim.wait(150, function() return false end)
    assert(not hl("lualine_a_normal").bg)
    contrast("lualine_a_normal", base)
    store.preview = nil
    contrast("PmenuSel", hl("PmenuSel").bg)
    for _, name in ipairs({"Normal", "Comment", "LineNr", "SnacksPickerFile", "SnacksPickerDirectory",
                           "BlinkCmpLabel", "BlinkCmpLabelMatch", "BlinkCmpLabelDetail", "BlinkCmpSource"}) do
      contrast(name, base)
      contrast(name, hl("BlinkCmpMenuSelection").bg)
    end
    for i=1,6 do contrast("RenderMarkdownH" .. i, base) end
    for name in pairs(labels) do assert(not hl(name).bg, name) end
  end
end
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
