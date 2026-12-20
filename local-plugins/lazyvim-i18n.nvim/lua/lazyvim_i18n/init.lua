local M = {}
local options, locale, started
local dictionary = require("lazyvim_i18n.dictionary")

function M.get_locale()
  return locale or "en"
end

-- Unknown messages stay intact. Translation is restricted to adapter UI fields.
function M.translate(text, domain, target_locale)
  return dictionary.translate(text, target_locale or M.get_locale(), domain, options and options.translations)
end

local function state_path()
  return options.state_file or (vim.fn.stdpath("state") .. "/lazyvim-i18n/locale")
end

-- Only one copy of the shared help tag is on runtimepath at a time.
-- Leave Neovim's global help language and all third-party tags alone.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local help_root = vim.fs.normalize(vim.uv.fs_realpath(root) or root) .. "/help/"
local active_help

local function refresh_help(language)
  local dir = language and (help_root .. (language == "zh_CN" and "zh" or "en"))
  if dir == active_help then
    return
  end
  local old = active_help
  if old then
    vim.opt.rtp:remove(old)
  end
  active_help = dir
  if not dir then
    return
  end
  vim.opt.rtp:append(dir)
  if old then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local buf = vim.api.nvim_win_get_buf(win)
      if
        vim.bo[buf].buftype == "help"
        and vim.startswith(vim.fs.normalize(vim.api.nvim_buf_get_name(buf)), old .. "/doc/")
      then
        vim.api.nvim_win_call(win, function()
          vim.cmd.help("windvim-mouse")
        end)
      end
    end
  end
end

function M.refresh()
  local language = started and M.get_locale() or nil
  refresh_help(language)
  require("lazyvim_i18n.popup").refresh(language)
  local view = package.loaded["lazy.view"]
  if view and view.visible() then
    view.view:update()
  end
  local wk = package.loaded["which-key.view"]
  if wk and wk.view and wk.view:valid() then
    wk.show()
  end
  local picker = package.loaded["snacks.picker.core.picker"]
  if picker then
    for _, active in ipairs(picker.get()) do
      active:update_titles()
      if active.opts.source == "keymaps" then
        active.list:update({ force = true })
      end
    end
  end
  local dashboard = package.loaded["snacks.dashboard"]
  if dashboard then
    dashboard.update()
  end
end

function M.set_locale(value, opts)
  assert(value == "en" or value == "zh_CN", "LazyVimLanguage: expected en or zh_CN")
  opts = opts or {}
  if options.persist and opts.persist ~= false then
    local path = state_path()
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    local ok = vim.fn.writefile({ value }, path)
    if ok ~= 0 then
      error("LazyVimLanguage: could not save " .. path)
    end
  end
  locale = value
  M.refresh()
  vim.api.nvim_exec_autocmds("User", { pattern = "LazyVimLanguageChanged", data = { locale = value } })
  return value
end

function M.toggle()
  return M.set_locale(locale == "zh_CN" and "en" or "zh_CN")
end

function M.setup(opts)
  if started then
    M.teardown()
  end
  options = vim.tbl_deep_extend("force", { locale = "zh_CN", persist = true, keymap = "<leader>uH" }, opts or {})
  locale = vim.env.LAZYVIM_LANGUAGE or options.locale
  if not vim.env.LAZYVIM_LANGUAGE and options.persist and vim.fn.filereadable(state_path()) == 1 then
    local saved = vim.fn.readfile(state_path())[1]
    if saved == "en" or saved == "zh_CN" then
      locale = saved
    else
      vim.notify(
        locale == "zh_CN" and "已保存的语言无效，已使用默认语言"
          or "i18n: invalid saved locale; using configured default",
        vim.log.levels.WARN
      )
    end
  end
  assert(locale == "en" or locale == "zh_CN", "i18n: locale must be en or zh_CN")
  started = true
  require("lazyvim_i18n.hooks").start()
  require("lazyvim_i18n.adapters").setup(M)
  vim.api.nvim_create_user_command("LazyVimLanguage", function(args)
    if args.args == "" then
      vim.notify(locale == "zh_CN" and "当前界面语言为简体中文（zh_CN）" or "LazyVim language: " .. locale)
    elseif args.args == "toggle" then
      M.toggle()
    else
      M.set_locale(args.args)
    end
  end, {
    nargs = "?",
    desc = "Set interface language (zh_CN/en/toggle)",
    complete = function()
      return { "zh_CN", "en", "toggle" }
    end,
  })
  if options.keymap then
    -- Respect an existing mapping rather than silently overwriting it.
    if vim.fn.maparg(options.keymap, "n") == "" then
      vim.keymap.set("n", options.keymap, M.toggle, { desc = "Switch UI Language (中文/English)" })
      M._mapped = true
    else
      vim.notify(
        locale == "zh_CN" and ("快捷键 " .. options.keymap .. " 已被占用，请使用 :LazyVimLanguage")
          or ("i18n: keymap already in use: " .. options.keymap .. "; use :LazyVimLanguage"),
        vim.log.levels.WARN
      )
    end
  end
  M.refresh()
end

function M.teardown()
  if not started then
    return
  end
  require("lazyvim_i18n.hooks").stop()
  vim.api.nvim_del_user_command("LazyVimLanguage")
  if M._mapped then
    vim.keymap.del("n", options.keymap)
    M._mapped = nil
  end
  locale = "en"
  started = false
  M.refresh()
end

return M
