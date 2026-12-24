local api = vim.api
local schema = require("windvim.settings.schema")
local store = require("windvim.settings.store")
local apply = require("windvim.settings.apply")
local M = {}
local active, open_picker
local ns = api.nvim_create_namespace("windvim.settings")
local function tr(zh, en)
  return schema.text({ zh, en })
end
local function display(field, value)
  local opt = schema.option(field, value)
  return tr(opt[2], opt[3] or opt[2])
end
local function fit(text, width)
  local length = vim.fn.strdisplaywidth(text)
  if length <= width then
    return text .. string.rep(" ", width - length)
  end
  local n = vim.fn.strchars(text)
  while n > 0 and vim.fn.strdisplaywidth(vim.fn.strcharpart(text, 0, n)) >= width do
    n = n - 1
  end
  return vim.fn.strcharpart(text, 0, n) .. "…"
end
local function layout()
  local w = math.max(1, math.min(86, vim.o.columns - 4))
  local h = math.max(1, math.min(16, vim.o.lines - 4))
  return {
    relative = "editor",
    width = w,
    height = h,
    row = math.max(0, math.floor((vim.o.lines - h - 2) / 2)),
    col = math.max(0, math.floor((vim.o.columns - w - 2) / 2)),
    border = "rounded",
    style = "minimal",
  }
end
function M.open(manage, pick_theme)
  if active and api.nvim_win_is_valid(active) then
    api.nvim_set_current_win(active)
    if pick_theme then
      open_picker()
    end
    return
  end
  local lang = package.loaded.lazyvim_i18n
  local origin = api.nvim_get_current_win()
  local session = apply.session(origin)
  local function snapshot()
    local data = store.snapshot()
    data.locale = lang and lang.get_locale() or "zh_CN"
    return data
  end
  local before = snapshot()
  local draft = vim.deepcopy(before)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "windvim-settings"
  local win = api.nvim_open_win(buf, true, layout())
  active = win
  vim.wo[win].wrap = false
  vim.wo[win].scrolloff = 0
  local maintenance = #schema.groups
  local group, index, query, sidebar = manage and maintenance or 1, 1, "", false
  local page
  local last_group, last_index = 1, 1
  local function managing()
    return group == maintenance and query == ""
  end
  local message, choosing, locale_conflict, search_origin
  local rows = {}
  local themes = require("windvim.settings.themes")
  local theme_choices, theme_filter
  local function preview_theme()
    local candidate = vim.deepcopy(draft)
    candidate["appearance.theme"] = theme_choices[choosing][1]
    return session.preview("appearance.theme", candidate)
  end
  local function choose_theme(filter)
    local options = themes.list(schema.by_key["appearance.theme"])
    if filter and filter ~= "" then
      options = vim.tbl_filter(function(opt)
        return (table.concat(opt, " ") .. " " .. (themes.name(opt[1]) or "")):lower():find(filter:lower(), 1, true)
          ~= nil
      end, options)
    end
    if #options == 0 then
      message = tr("没有匹配的配色", "No matching themes")
      return
    end
    theme_choices, theme_filter = options, filter
    choosing = 1
    if filter then
      preview_theme()
    else
      for i, opt in ipairs(options) do
        if opt[1] == draft["appearance.theme"] then
          choosing = i
          break
        end
      end
    end
  end
  local function cancel_choice()
    if theme_choices then
      session.preview("appearance.transparent", draft)
      theme_choices, theme_filter = nil, nil
    end
    choosing = nil
  end
  local function valid()
    return api.nvim_win_is_valid(win) and active == win
  end
  local function wide()
    return vim.o.columns >= 80 and vim.o.lines >= 22 and query == ""
  end
  local function refresh()
    if managing() then
      page = page or require("windvim.center").page()
      rows = page.rows
      index = math.min(index, #rows)
      return
    end
    rows = {}
    for _, f in ipairs(schema.items) do
      local match = table.concat({ f.key, unpack(f.name) }, " "):lower():find(query:lower(), 1, true)
      if (query ~= "" and match) or (query == "" and f.group == group) then
        table.insert(rows, f)
      end
    end
    index = math.max(1, math.min(index, #rows))
  end
  local function count()
    local n = 0
    for k, v in pairs(draft) do
      if v ~= before[k] then
        n = n + 1
      end
    end
    return n
  end
  local function render()
    if not valid() then
      return
    end
    refresh()
    local field = not managing() and rows[index] or nil
    local w, h = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
    local lines, marks = {}, {}
    local focus_start, focus_end = 0, -1
    local function add(text, hl)
      lines[#lines + 1] = " " .. fit(text, math.max(1, w - 2))
      if hl then
        marks[#lines] = hl
      end
    end
    local changed = count()
    local state = changed > 0 and ("  • " .. changed .. tr(" 项未保存", " unsaved")) or ""
    add(
      "WindVim   /   "
        .. tr("管理中心", "Manager")
        .. "   ·   "
        .. (managing() and tr("插件维护", "Maintenance") or tr("偏好设置", "Settings"))
        .. state,
      "Title"
    )
    local title = query ~= "" and ("/ " .. query) or schema.text(schema.groups[group])
    add(
      theme_choices
          and (schema.text(field.name) .. "   " .. choosing .. "/" .. #theme_choices .. "   " .. (theme_filter or ""))
        or choosing and schema.text(field.name)
        or (
          wide()
            and (fit(tr("分类", "Category"), 19) .. (managing() and tr("操作", "Actions") or tr(
              "设置项",
              "Preferences"
            )))
          or title
        ),
      "Comment"
    )
    local cursor = 3
    local height = math.max(1, h - 7)
    local selected = choosing or index
    local first = math.max(1, selected - height + 1)
    if theme_choices then
      first = math.max(1, math.min(selected - math.floor(height / 2), #theme_choices - height + 1))
    end
    for line = 1, height do
      local i = first + line - 1
      local left = ""
      if wide() then
        local cat = schema.groups[line]
        left = fit(cat and ((line == group and "› " or "  ") .. schema.text(cat)) or "", 16) .. " │ "
      end
      local body = ""
      local focus = sidebar and line == group or not sidebar and i == selected
      local hl
      if choosing then
        local choice = (theme_choices or field.options)[i]
        if choice then
          body = (choice[1] == draft[field.key] and "✓ " or "  ") .. display(field, choice[1])
        end
      elseif managing() and rows[i] then
        local action = rows[i]
        body = (action.key and ("[" .. action.key .. "]  ") or "") .. action.label
        hl = action.hl
      elseif rows[i] then
        local f = rows[i]
        local marker = draft[f.key] ~= before[f.key] and "*" or " "
        body = marker
          .. fit(schema.text(f.name), math.max(8, math.floor((w - 4 - vim.fn.strdisplaywidth(left)) * 0.53)))
          .. display(f, draft[f.key])
        if marker == "*" then
          hl = "DiagnosticWarn"
        end
      elseif #rows == 0 and line == 1 then
        body = tr("没有匹配项", "No matches")
      end
      if focus then
        cursor = #lines + 1
        if wide() then
          if sidebar then
            focus_end = #left - 3
          else
            focus_start = #left + 1
          end
        end
      end
      add(left .. body, focus and "Visual" or hl)
    end
    local detail = field and schema.text(field.help) or ""
    local info = field
        and (tr("原值  ", "Saved  ") .. display(field, before[field.key]) .. "    " .. tr("默认  ", "Default  ") .. display(
          field,
          field.default
        ))
      or ""
    if field and field.key == "appearance.animation" and (vim.env.NO_COLOR or vim.env.WINDVIM_ANIMATION == "0") then
      detail = tr("环境变量已暂停动画", "Animation disabled by environment")
    elseif field and field.key == "locale" and (not lang or vim.env.LAZYVIM_LANGUAGE) then
      detail =
        tr("语言由环境变量指定或汉化插件未启用", "Language is set by environment or unavailable")
    elseif field and field.key == "appearance.theme" then
      info = tr("当前 ", "Now ")
        .. (vim.g.colors_name or "default")
        .. "   ·   "
        .. tr("已保存 ", "Saved ")
        .. display(field, before[field.key])
      if theme_choices then
        detail = tr(
          "↑↓ 预览   / 搜索配色   Enter 放入草稿",
          "↑↓ preview   / filter themes   Enter select for draft"
        )
      end
    elseif field and field.key == "appearance.transparent" then
      local palette = require("windvim.palette")
      local c = palette.get()
      local current = palette.managed() and display(field, c.transparent) or tr("主题原生", "Scheme default")
      if c.transparent_statusline and not c.transparent then
        current = tr("仅底栏透明", "Statusline only")
      end
      info = info .. "    " .. tr("当前 ", "Now ") .. current
    end
    add(string.rep("─", math.max(0, w - 2)), "FloatBorder")
    if managing() then
      add(page.status, page.ok and "DiagnosticOk" or "DiagnosticWarn")
      add(page.info, "Comment")
      add(
        message
          or (
            changed > 0 and tr("s 保存   m 偏好设置   Tab 分类", "s save   m settings   Tab categories")
            or tr("s 偏好设置   Tab 分类   / 搜索设置", "s settings   Tab categories   / search settings")
          ),
        "Comment"
      )
      add(
        tr(
          "Enter 执行   q 关闭   更新或回滚后请重启",
          "Enter run   q close   Restart after updates or restore"
        ),
        "Title"
      )
    else
      add(detail)
      add(info, "Comment")
      add(
        message
          or (theme_choices and tr("仅在保存后改变启动配色", "Only saved changes affect startup"))
          or (store.status and ("settings.json · " .. store.status))
          or tr(
            "Tab 分类   m 插件维护   / 搜索   r 还原   R 重置全部",
            "Tab category   m maintenance   / search   r reset   R reset all"
          ),
        message and "DiagnosticInfo" or "Comment"
      )
      add(
        theme_choices and tr("s 保存全部设置   Esc 取消预览", "s save all settings   Esc cancel preview")
          or choosing and tr("Enter 选择   Esc 取消", "Enter select   Esc cancel")
          or tr("Enter 修改   s 保存   q 返回", "Enter edit   s save   q back"),
        "Title"
      )
    end
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for line, hl in pairs(marks) do
      if hl == "Visual" and wide() then
        api.nvim_buf_set_extmark(buf, ns, line - 1, focus_start, {
          end_col = focus_end < 0 and #lines[line] or focus_end,
          hl_group = hl,
        })
      else
        api.nvim_buf_set_extmark(buf, ns, line - 1, 0, { line_hl_group = hl })
      end
    end
    api.nvim_win_set_cursor(win, { cursor, math.max(1, focus_start) })
  end
  local function close()
    api.nvim_win_close(win, true)
  end
  local function ask(prompt, choices, callback)
    vim.ui.select(choices, { prompt = prompt }, function(_, i)
      if valid() and i then
        callback(i)
      end
    end)
  end
  local function reset_session()
    local keep = draft["appearance.theme"] == store.get("appearance.theme")
      and draft["appearance.transparent"] == store.get("appearance.transparent")
    local applied = session.restore(keep)
    apply.commit(before, applied)
    session = apply.session(origin)
    before = snapshot()
  end
  local function save(leave, force)
    if locale_conflict then
      ask(
        tr("语言已在其他位置修改", "Language changed elsewhere"),
        { tr("使用当前语言", "Use current"), tr("保留草稿", "Keep draft") },
        function(i)
          locale_conflict = nil
          before.locale = lang.get_locale()
          if i == 1 then
            draft.locale = before.locale
          end
          render()
        end
      )
      return
    end
    local ok, result, key = pcall(store.save, before, draft, force)
    if not ok then
      message = tr("保存失败 · ", "Save failed · ") .. tostring(result)
      render()
      return
    end
    if result == "corrupt" then
      ask(
        tr("设置文件损坏，备份后重建？", "Back up and replace damaged settings?"),
        { tr("取消", "Cancel"), tr("备份并重建", "Back up and replace") },
        function(i)
          if i == 2 then
            save(leave, "backup")
          end
        end
      )
      return
    elseif result == "conflict" then
      ask(tr("其他窗口更改了 ", "Another window changed ") .. schema.text(schema.by_key[key].name), {
        tr("取消", "Cancel"),
        tr("重新载入并放弃草稿", "Reload and discard draft"),
        tr("以草稿为准", "Use my edits"),
      }, function(i)
        if i == 2 then
          store.reload()
          reset_session()
          draft = vim.deepcopy(before)
          render()
        elseif i == 3 then
          save(leave, "overwrite")
        end
      end)
      return
    elseif result == "newer" then
      message = tr("配置版本更高，只读", "Newer settings version, read only")
      render()
      return
    end
    local layout_changed = draft["ai.width"] ~= before["ai.width"]
      or draft["ai.limit"] ~= before["ai.limit"]
      or draft["terminal.size"] ~= before["terminal.size"]
    local locale = draft.locale
    local switch = before.locale ~= locale
    reset_session()
    draft = vim.deepcopy(before)
    if switch and lang then
      local success = pcall(lang.set_locale, locale)
      if not success then
        draft.locale = locale
        message = tr("其他设置已保存，语言保存失败", "Saved except language. Retry.")
        render()
        return
      end
      before.locale, draft.locale = locale, locale
    end
    message = layout_changed
        and tr("已保存 · 布局偏好下次打开时生效", "Saved · Layout applies on next open")
      or tr("已保存", "Saved")
    if leave then
      close()
    else
      render()
    end
  end
  local function locked(f)
    return f.key == "locale" and (not lang or vim.env.LAZYVIM_LANGUAGE)
  end
  local function change(f, value)
    if locked(f) then
      return
    end
    local previous = draft[f.key]
    draft[f.key] = value
    if session.preview(f.key, draft) == false then
      draft[f.key] = previous
      return false
    end
    return true
  end
  local function exit()
    if choosing then
      cancel_choice()
    elseif query ~= "" then
      index, query = search_origin or 1, ""
    elseif count() == 0 then
      close()
    else
      ask(
        tr("尚有未保存的设置", "Unsaved settings"),
        { tr("继续编辑", "Keep editing"), tr("放弃", "Discard"), tr("保存并返回", "Save and return") },
        function(i)
          if i == 2 then
            close()
          elseif i == 3 then
            save(true)
          end
        end
      )
    end
  end
  local function category(delta)
    group = (group - 1 + delta) % #schema.groups + 1
    query, index, choosing = "", 1, nil
  end
  local function move(delta)
    if choosing then
      choosing = (choosing - 1 + delta) % #(theme_choices or rows[index].options) + 1
      if theme_choices then
        preview_theme()
      end
    elseif sidebar then
      category(delta)
    elseif #rows > 0 then
      index = (index - 1 + delta) % #rows + 1
    end
  end
  local function run_action(action)
    if action.key == "d" then
      page = nil
      index = 1
    elseif action.run then
      if count() > 0 then
        message = tr("请先按 s 保存草稿，或按 q 放弃修改", "Save edits with s or discard with q first")
        return
      end
      close()
      action.run()
    end
  end
  local function edit(f)
    if sidebar then
      sidebar = false
      return
    end
    if managing() then
      run_action(f)
      return
    end
    if not f or locked(f) then
      return
    end
    if choosing then
      if change(f, (theme_choices or f.options)[choosing][1]) == false then
        return
      end
      choosing, theme_choices, theme_filter = nil, nil, nil
    elseif f.key == "appearance.theme" then
      choose_theme()
    elseif #f.options == 2 and type(f.default) == "boolean" then
      change(f, not draft[f.key])
    else
      choosing = select(2, schema.option(f, draft[f.key]))
    end
  end
  local function map(lhs, fn)
    for _, key in ipairs(lhs) do
      vim.keymap.set("n", key, function()
        message = nil
        if theme_choices and vim.tbl_contains({ "m", "<Tab>", "h", "l", "<Right>", "<Left>" }, key) then
          cancel_choice()
        end
        if managing() and not sidebar and page.actions[key] then
          run_action(page.actions[key])
        elseif fn then
          fn(rows[index])
        end
        render()
      end, { buffer = buf, nowait = true, silent = true })
    end
  end
  map({ "u", "b", "d" })
  map({ "m" }, function()
    if managing() then
      group, index, sidebar = last_group, last_index, false
      return
    end
    if query == "" then
      last_group, last_index = group, index
    end
    group, index, query, sidebar, choosing = maintenance, 1, "", false, nil
    page = nil
  end)
  map({ "j", "<Down>" }, function()
    move(1)
  end)
  map({ "k", "<Up>" }, function()
    move(-1)
  end)
  map({ "h", "<Left>" }, function()
    if wide() then
      sidebar = true
      choosing = nil
    else
      category(-1)
    end
  end)
  map({ "l", "<Right>" }, function()
    if wide() then
      sidebar = false
    else
      category(1)
    end
  end)
  map({ "<Tab>" }, function()
    if wide() then
      sidebar = not sidebar
      choosing = nil
    else
      category(1)
    end
  end)
  map({ "<CR>", "<Space>" }, edit)
  map({ "q", "<Esc>" }, exit)
  map({ "s" }, function()
    if theme_choices then
      edit(rows[index])
    end
    if managing() and count() == 0 then
      group, index, sidebar = last_group, last_index, false
    elseif not choosing then
      save(false)
    end
  end)
  map({ "r" }, function(f)
    if f and not choosing and not sidebar and not managing() then
      change(f, f.default)
    end
  end)
  map({ "R" }, function()
    if choosing or managing() then
      return
    end
    ask(
      tr("将全部设置还原为默认值？", "Reset all settings?"),
      { tr("取消", "Cancel"), tr("重置", "Reset") },
      function(i)
        if i == 2 then
          for _, f in ipairs(schema.items) do
            change(f, f.default)
          end
          render()
        end
      end
    )
  end)
  map({ "/" }, function()
    if theme_choices then
      vim.ui.input({ prompt = tr("搜索配色", "Filter themes"), default = theme_filter or "" }, function(input)
        if input and valid() and theme_choices then
          choose_theme(input)
          render()
        end
      end)
      return
    end
    if choosing then
      return
    end
    vim.ui.input({ prompt = tr("搜索设置", "Search settings"), default = query }, function(input)
      if input and valid() then
        if query == "" then
          search_origin = index
        end
        query, index, sidebar = input, input == "" and search_origin or 1, false
        render()
      end
    end)
  end)
  local events = api.nvim_create_augroup("WindVimSettings", { clear = true })
  api.nvim_create_autocmd("VimResized", {
    group = events,
    callback = function()
      if valid() then
        api.nvim_win_set_config(win, layout())
        if not wide() then
          sidebar = false
        end
        render()
      end
    end,
  })
  api.nvim_create_autocmd("User", {
    group = events,
    pattern = "LazyVimLanguageChanged",
    callback = function()
      if not valid() or not lang then
        return
      end
      page = nil
      if before.locale == draft.locale then
        before.locale, draft.locale = lang.get_locale(), lang.get_locale()
      else
        locale_conflict = true
      end
      render()
    end,
  })
  api.nvim_create_autocmd("WinClosed", {
    -- Restoring a preview must also run ColorScheme handlers (palette and lualine).
    nested = true,
    group = events,
    pattern = tostring(win),
    once = true,
    callback = function()
      active, open_picker = nil, nil
      api.nvim_del_augroup_by_id(events)
      session.restore()
    end,
  })
  open_picker = function()
    group, index, query, sidebar = 1, 1, "", false
    choose_theme()
    render()
  end
  if pick_theme then
    open_picker()
  else
    render()
  end
end
return M
