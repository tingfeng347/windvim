-- These roles also work before lazy.nvim is installed. Source: https://catppuccin.com/palette/
-- Preserve WindVim's existing Mocha overrides (including Kitty's blue-channel offsets).
local M = {}
local mocha = {
  bg = "NONE",
  base = "#1E1E2F",
  text = "#CDD6F4",
  muted = "#9399B3",
  border = "#B8BDC7",
  selected = "#45475B",
  separator = "#45475B",
  track = "#313244",
  thumb = "#585B70",
  accent = "#89B4FB",
  title = "#5FA8D3",
  line = "#7F96BD",
  status = "#BAC2DE",
  menu = "#A6E3A2",
  headings = { "#F38BA9", "#FAB388", "#F9E2B0", "#A6E3A2", "#74C7ED", "#B4BEFF" },
  wind = "#7099CE",
  orbit = "#A18BC7",
  spark = "#F4D58D",
  wordmark = "#DCE4F5",
}

-- Fixed WindVim Latte accents. Other schemes keep their own palette.
local base, text = "#eff1f5", "#4c4f69"
local selected = "#dce0e8"
local accents = {
  rosewater = "#8a5549",
  flamingo = "#954f4f",
  pink = "#93477f",
  mauve = "#7f35e0",
  red = "#c40d35",
  maroon = "#b1343d",
  peach = "#ab4000",
  yellow = "#8c580f",
  green = "#2a6e1b",
  teal = "#0e6b71",
  sky = "#006a95",
  sapphire = "#156d7d",
  blue = "#1a59d7",
  lavender = "#4d5cb0",
}
M.latte_accents = accents

local latte = {
  light = true,
  bg = base,
  base = base,
  text = text,
  muted = "#5c5f77",
  border = "#6c6f85",
  selected = selected,
  separator = "#acb0be",
  track = "#ccd0da",
  thumb = "#7c7f93",
  accent = accents.blue,
  title = accents.blue,
  line = "#5c5f77",
  status = text,
  menu = accents.blue,
  headings = { accents.red, accents.peach, accents.yellow, accents.green, accents.sapphire, accents.mauve },
  wind = accents.blue,
  orbit = accents.mauve,
  spark = accents.yellow,
  wordmark = text,
}

function M.managed()
  return vim.g.colors_name == "catppuccin-latte" or vim.g.colors_name == "catppuccin-mocha"
end

-- Capture the scheme before WindVim clears backgrounds. Delayed refreshes must
-- reuse these colours instead of sampling the already modified Normal group.
local native
function M.capture()
  native = nil
  local name = vim.g.colors_name
  if not name or M.managed() then
    return
  end
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local c = vim.deepcopy(vim.o.background == "light" and latte or mocha)
  if normal.bg then
    c.base = ("#%06x"):format(normal.bg)
  end
  if normal.fg then
    c.text = ("#%06x"):format(normal.fg)
  end
  c.name = name
  native = c
end

function M.get()
  local c = native and native.name == vim.g.colors_name and native or (vim.o.background == "light" and latte or mocha)
  local store = require("windvim.settings.store")
  local mode = store.preview
  if mode == nil then
    mode = store.get("appearance.transparent")
  end
  -- The first-run screen uses the built-in Latte/Mocha palette before plugins load.
  local managed = M.managed() or vim.g.windvim_installing == true
  c.transparent = managed and (mode == true or (mode == "auto" and not c.light))
  c.transparent_statusline = M.managed() and mode ~= false
  c.bg = c.transparent and "NONE" or c.base
  return c
end

return M
