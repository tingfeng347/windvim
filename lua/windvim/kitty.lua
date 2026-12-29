-- A transparent Latte surface inherits Kitty's default background, which can
-- still be black even when Neovim's 'background' is light. Scope the change
-- to this terminal and pop its actual previous colors, not the config defaults.
-- https://sw.kovidgoyal.net/kitty/color-stack/
local M = {}
local api = vim.api
local pushed = false

function M.available()
  if
    require("windvim.terminal_background").windows()
    or not api.nvim_ui_send
    or not vim.env.KITTY_WINDOW_ID
    or vim.env.TMUX
    or vim.env.STY
    or vim.env.ZELLIJ
  then
    return false
  end
  -- nvim_ui_send broadcasts to all stdout TTYs. Never color an unrelated UI.
  local uis = api.nvim_list_uis()
  return #uis == 1 and uis[1].stdout_tty == true and uis[1].term_name == "xterm-kitty"
end

local function restore()
  if pushed then
    api.nvim_ui_send("\027]30101\007")
    pushed = false
  end
end

local function sync()
  local palette = require("windvim.palette")
  local c = palette.get()
  if not M.available() or not c.light or not c.transparent then
    restore()
    return
  end
  if pushed then
    return
  end
  local colors = ("\027]10;%s\007\027]11;%s\007\027]12;%s\007\027]21;cursor_text=%s\007"):format(
    c.text,
    c.base,
    c.text,
    c.base
  )
  api.nvim_ui_send("\027]30001\007" .. colors)
  pushed = true
end

function M.setup()
  local group = api.nvim_create_augroup("WindVimKittyColors", { clear = true })
  api.nvim_create_autocmd({ "ColorScheme", "UIEnter", "VimResume" }, { group = group, callback = sync })
  api.nvim_create_autocmd({ "VimSuspend", "VimLeavePre" }, { group = group, callback = restore })
  sync()
end

return M
