-- The terminal and compositor own opacity and blur. WindVim can only clear
-- cell fills and, when reversible, match the terminal color to the theme.
local M = {}
local api = vim.api
local original, owner, applied
local linux = vim.uv.os_uname().sysname == "Linux"

-- Windows Terminal also hosts WSL. Leave its colors and acrylic to the profile.
function M.windows()
  return vim.fn.has("win32") == 1 or vim.env.WT_SESSION ~= nil
end

-- Do not broadcast a palette change across UIs or into a multiplexer. A pane
-- may inherit the terminal's environment while sharing its colors with others.
local function direct()
  if M.windows() or not api.nvim_ui_send or vim.env.TMUX or vim.env.STY or vim.env.ZELLIJ then
    return nil
  end
  local uis = api.nvim_list_uis()
  local ui = uis[1]
  if
    #uis == 1
    and ui.stdout_tty
    and not (ui.term_name or ""):match("^screen")
    and not (ui.term_name or ""):match("^tmux")
  then
    return ui.chan
  end
end

-- Keep the terminal's original precision. Never replay an arbitrary response.
local function parse(response)
  local r, g, b = response:match("^\027%]11;rgb:(%x+)/(%x+)/(%x+)$")
  if not r or #r > 4 or #g > 4 or #b > 4 then
    return nil
  end
  return "rgb:" .. r .. "/" .. g .. "/" .. b
end

-- Ask before loading the user's theme: Neovim itself may change 'background'
-- on an OSC 11 response. Don't probe inside ColorScheme or during a preview.
local function query()
  local result, done
  local id = api.nvim_create_autocmd("TermResponse", {
    callback = function(ev)
      local s = ev.data.sequence
      result = result or parse(s)
      done = result or s == "\027[0n"
    end,
  })
  api.nvim_ui_send("\027]11;?\007\027[5n")
  vim.wait(80, function()
    return done
  end, 5)
  api.nvim_del_autocmd(id)
  return result
end

function M.enabled(mode, light)
  local matches = light == (require("windvim.settings.store").startup == "light")
  if M.windows() then
    -- Let the native background show through when contrast is safe. No OSC.
    return matches
  end
  if mode == false then
    return false
  end
  if require("windvim.kitty").available() then
    return true
  end
  local reversible = original ~= nil and direct() == owner
  if mode == "auto" then
    return linux and reversible and matches
  end
  return mode == true and (reversible or matches)
end

local function restore()
  if applied and direct() == owner then
    api.nvim_ui_send("\027]11;" .. original .. "\007")
    applied = nil
  end
end

local function sync()
  if not original or direct() ~= owner then
    return
  end
  local palette = require("windvim.palette")
  local c = palette.get()
  local store = require("windvim.settings.store")
  local mode = store.preview
  if mode == nil then
    mode = store.get("appearance.transparent")
  end
  if not c.transparent or mode ~= true then
    restore()
  elseif applied ~= c.base then
    api.nvim_ui_send("\027]11;" .. c.base .. "\007")
    applied = c.base
  end
end

function M.setup()
  if owner or M.windows() or require("windvim.kitty").available() or not vim.o.ttyfast then
    return
  end
  owner = direct()
  if not owner then
    return
  end
  original = query()
  if not original then
    return
  end
  local group = api.nvim_create_augroup("WindVimTerminalBackground", { clear = true })
  api.nvim_create_autocmd({ "ColorScheme", "UIEnter", "VimResume" }, { group = group, callback = sync })
  api.nvim_create_autocmd({ "VimSuspend", "VimLeavePre" }, { group = group, callback = restore })
end

return M
