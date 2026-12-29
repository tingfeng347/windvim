local store = require("windvim.settings.store")
local api = vim.api
local themes = require("windvim.settings.themes")
local M = {}
local defaults
local keys = { number = "editor.numbers", relativenumber = "editor.numbers", wrap = "editor.wrap" }

local function options(values)
  local mode = values["editor.numbers"]
  local opts = {
    number = mode == "absolute" or mode == "both",
    relativenumber = mode == "relative" or mode == "both",
    wrap = values["editor.wrap"],
  }
  for name, key in pairs(keys) do
    if values[key] == "auto" then
      opts[name] = defaults[name]
    end
  end
  return opts
end

local function regular(win)
  if not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).relative ~= "" then
    return false
  end
  local b = vim.bo[api.nvim_win_get_buf(win)]
  return b.buftype == "" and b.filetype ~= "snacks_dashboard"
end

-- Loaded after LazyVim's defaults and before filetype-specific options.
function M.setup()
  require("windvim.settings.runtime").start()
  defaults =
    { number = vim.o.number, relativenumber = vim.o.relativenumber, wrap = vim.o.wrap, format = vim.g.autoformat }
  local values = store.snapshot()
  for name, value in pairs(options(values)) do
    if values[keys[name]] ~= "auto" then
      vim.opt[name] = value
    end
  end
  if values["editor.format"] ~= "auto" then
    vim.g.autoformat = values["editor.format"]
  end
end

local function appearance(name, bg, transparent)
  local previous, prev_bg, prev_mode = vim.g.colors_name, vim.o.background, store.preview
  store.preview = transparent
  local ok, err = pcall(themes.load, name, bg)
  if not ok then
    store.preview = prev_mode
    pcall(themes.load, previous, prev_bg)
    vim.notify(tostring(err), vim.log.levels.WARN)
  end
  return ok
end

function M.session(win)
  local original, changed = {}, {}
  local buf = api.nvim_win_get_buf(win)
  local background, original_name = vim.o.background, vim.g.colors_name
  local last_name
  local function same()
    return regular(win) and api.nvim_win_get_buf(win) == buf
  end
  local function restore(keep)
    local applied = last_name and vim.g.colors_name == last_name
    if applied and not keep then
      appearance(original_name, background, nil)
    end
    store.preview = nil
    last_name = nil
    if same() then
      for name, value in pairs(changed) do
        if vim.wo[win][0][name] == value then
          vim.wo[win][0][name] = original[name]
        end
      end
    end
    original, changed = {}, {}
    return applied and keep
  end
  local function preview(key, draft)
    if key == "appearance.theme" or key == "appearance.transparent" then
      local theme = draft["appearance.theme"]
      local name, bg = themes.name(theme), store.startup
      if key == "appearance.transparent" and theme == store.get("appearance.theme") then
        name, bg = original_name, background
      end
      if not appearance(name, bg, draft["appearance.transparent"]) then
        return false
      end
      last_name = vim.g.colors_name
      return true
    elseif same() and (key == "editor.wrap" or key == "editor.numbers") then
      for name, value in pairs(options(draft)) do
        if keys[name] == key then
          if original[name] == nil then
            original[name] = vim.wo[win][0][name]
          end
          changed[name] = value
          vim.wo[win][0][name] = value
        end
      end
    end
  end
  return { preview = preview, restore = restore }
end

function M.commit(before, applied)
  local current = store.snapshot()
  if
    not applied
    and (
      before["appearance.theme"] ~= current["appearance.theme"]
      or before["appearance.transparent"] ~= current["appearance.transparent"]
    )
  then
    local theme = current["appearance.theme"]
    if theme ~= before["appearance.theme"] then
      appearance(themes.name(theme), store.startup, nil)
    else
      appearance(vim.g.colors_name, vim.o.background, nil)
    end
  end
  if before["editor.format"] ~= current["editor.format"] then
    local format = current["editor.format"]
    if format == "auto" then
      format = defaults.format
    end
    vim.g.autoformat = format
  end
  local old = options(before)
  for name, value in pairs(options(current)) do
    if before[keys[name]] ~= current[keys[name]] then
      for _, win in ipairs(api.nvim_list_wins()) do
        -- Window options have a per-window default. Updating it in the
        -- settings float alone would lose the change when the float closes.
        if api.nvim_win_get_config(win).relative == "" then
          api.nvim_win_call(win, function()
            vim.opt_global[name] = value
          end)
        end
        if regular(win) and (vim.wo[win][0][name] == old[name] or name ~= "wrap") then
          vim.wo[win][0][name] = value
        end
      end
    end
  end
end
return M
