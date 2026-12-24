-- The settings store is read before lazy.nvim loads. Keep validation independent
-- of the runtime path, and discover installed themes only on opening the list.
local M = {}
local aliases = { light = "catppuccin-latte", dark = "catppuccin-mocha" }

function M.name(value)
  if type(value) == "string" then
    return aliases[value] or value:match("^scheme:([%w_%.%-]+)$")
  end
end

function M.list(field)
  local options = vim.deepcopy(field.options)
  -- M.load resolves these aliases to the same two built-in choices.
  local seen = {
    ["catppuccin-latte"] = true,
    ["catppuccin-mocha"] = true,
    ["catppuccin"] = true,
    ["catppuccin-nvim"] = true,
  }
  -- Include unloaded plugins, just as the original Snacks picker does.
  for _, item in ipairs(require("snacks.picker.source.vim").colorschemes()) do
    local name = item.text
    if not seen[name] and M.name("scheme:" .. name) then
      seen[name] = true
      table.insert(options, { "scheme:" .. name, name })
    end
  end
  return options
end

function M.load(name, background)
  if name == "catppuccin" or name == "catppuccin-nvim" or not name then
    name = aliases[background]
  end
  -- Dual-mode schemes inherit 'background'. Never inherit a preceding preview.
  if not name:match("^catppuccin%-") and vim.o.background ~= background then
    vim.o.background = background
  end
  vim.cmd.colorscheme(name)
end

function M.start()
  local store = require("windvim.settings.store")
  local value = store.get("appearance.theme")
  local name = M.name(value)
  if name and value ~= "light" and value ~= "dark" then
    local ok = pcall(M.load, name, store.startup)
    if ok then
      return
    end
    vim.schedule(function()
      vim.notify(
        "WindVim · " .. name .. " unavailable / 配色不可用，已回退到 Catppuccin",
        vim.log.levels.WARN
      )
    end)
    vim.o.background = store.startup
  end
  require("catppuccin").load()
end
return M
