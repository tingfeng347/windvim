local api = vim.api
local schema = require("windvim.settings.schema")
local store = require("windvim.settings.store")
local apply = require("windvim.settings.apply")
local list = require("windvim.settings.list")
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
local layout = require("windvim.settings.layout")
local fit = layout.fit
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
  local win = api.nvim_open_win(buf, true, layout.window())
  active = win
  vim.wo[win].wrap = false
  vim.wo[win].scrolloff = 0
  local maintenance = #schema.groups
  local native_background = require("windvim.terminal_background").windows()
  local function system_owned(f)
    return native_background and f.key == "appearance.transparent"
  end
  local group, index, query, sidebar = manage and maintenance or 1, 1, "", false
  local page, report, pending
  local hit, divider, visible = {}, 0, 1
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
      page = page or require("windvim.center").page(report, pending)
      rows = page.rows
      index = math.min(index, #rows)
      return
    end
    rows = {}
    for _, f in ipairs(schema.items) do
      local match = table.concat({ f.key, unpack(f.name) }, " "):lower():find(query:lower(), 1, true)
      if
        not system_owned(f)
        and (
          (query == "*" and draft[f.key] ~= f.default)
          or (query ~= "" and query ~= "*" and match)
          or (query == "" and f.group == group)
        )
      then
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
    local lines, marks, accents = {}, {}, {}
    hit = {}
    divider = wide() and math.max(19, math.min(34, math.floor(w * 0.2))) or 0
    local focus_start = 0
    local function add(text, hl)
      lines[#lines + 1] = " " .. fit(text, math.max(1, w - 2))
      if hl then
        marks[#lines] = hl
      end
    end
    local changed = count()
    local state = changed > 0 and ("  • " .. changed .. tr(" 项未保存", " unsaved")) or ""
    local header = "WindVim   /   "
      .. tr("管理中心", "Manager")
      .. "   ·   "
      .. (managing() and tr("插件维护", "Maintenance") or tr("偏好设置", "Settings"))
    local search = tr("[ / 搜索设置 ]", "[ / Search ]")
    if w > 82 then
      header = fit(header, w - 3 - vim.fn.strdisplaywidth(search .. state)) .. search
    end
    add(header .. state, "Title")
    local title = query == "*" and tr("非默认设置", "Non-default")
      or query ~= "" and ("/ " .. query)
      or schema.text(schema.groups[group])
    local choices = theme_choices or (choosing and field.options)
    if choices then
      title = schema.text(field.name) .. "   " .. choosing .. "/" .. #choices .. "   " .. (theme_filter or "")
    else
      title = title .. "   ·   " .. #rows
    end
    add((wide() and fit(tr("分类", "Categories"), divider) or "") .. title, "Comment")
    local cursor = 3
    local height = math.max(1, h - 7)
    visible = height
    local selected = choosing or index
    local cats = wide() and list.categories(group, height) or {}
    local entries = list.entries(rows, selected, height, choices, query ~= "")
    for line = 1, height do
      local cat = cats[line] or {}
      local entry = entries[line] or {}
      local i = entry.index
      local left = ""
      local cat_active = cat.index == group
      if wide() then
        local label = cat.title or (cat.name and ((cat_active and "› " or "  ") .. cat.name)) or ""
        left = fit(label, divider - 3) .. " │ "
      end
      local body, hl = "", nil
      local focus = sidebar and cat_active or not sidebar and i == selected
      local width = w - 2 - divider
      if entry.title then
        body = entry.title .. "  " .. string.rep("─", math.max(0, width - vim.fn.strdisplaywidth(entry.title) - 2))
        hl = "Comment"
      elseif choices and i then
        local choice = choices[i]
        body = (choice[1] == draft[field.key] and "✓ " or "  ") .. display(field, choice[1])
      elseif managing() and i then
        local action = rows[i]
        body = (action.key and ("[" .. action.key .. "]  ") or "") .. action.label
        hl = action.hl
      elseif i then
        local f = rows[i]
        local value = draft[f.key]
        local marker = value ~= before[f.key] and "*" or " "
        local label = schema.text(f.name)
        if query ~= "" then
          label = label .. "  ·  " .. schema.text(schema.groups[f.group])
        end
        local val = display(f, value)
        if value == "auto" and f.toggle ~= nil then
          val = (f.toggle and "● " or "○ ")
            .. tr(f.toggle and "开 · 默认" or "关 · 默认", f.toggle and "On · Default" or "Off · Default")
        elseif type(value) == "boolean" then
          val = (value and "● " or "○ ") .. val
        end
        local arrow = (f.toggle ~= nil or type(f.default) == "boolean") and "" or " ›"
        local col = math.max(6, math.floor((width - 4) * (query ~= "" and 0.62 or 0.53)))
        body = marker .. fit(label, col) .. fit(val, math.max(1, width - col - 4)) .. arrow
        if marker == "*" then
          hl = "DiagnosticWarn"
        end
      elseif #rows == 0 and line == 1 then
        body = tr("没有匹配项", "No matches")
      end
      local row = #lines + 1
      hit[row] = { category = cat.index, item = i }
      if focus then
        cursor = row
        if not sidebar then
          focus_start = #left + 1
        end
      end
      add(left .. body, not wide() and (focus and "Visual" or hl) or nil)
      if wide() then
        accents[row] = {
          split = #left + 1,
          left = cat.title and "Title" or cat_active and (sidebar and "Visual" or "Directory"),
          right = (focus and not sidebar) and "Visual" or hl,
        }
      end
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
      if not palette.managed() then
        detail = tr(
          "此主题保留原生背景。Latte 和 Mocha 支持透明。",
          "Native background. Transparency is available with Latte and Mocha."
        )
      elseif draft[field.key] == true and not c.transparent then
        detail = tr(
          "终端底色与主题不匹配，已保留实色。请先调整终端配色。",
          "Solid for contrast. Match the terminal background to your theme."
        )
      elseif draft[field.key] == "auto" then
        detail = tr(
          "跟随终端环境。选“开”允许同步明暗底色，模糊由终端或桌面提供。",
          "On can sync terminal colors. Blur comes from the terminal or desktop."
        )
      end
      info = info .. "    " .. tr("当前 ", "Now ") .. current
    end
    if field and field.when then
      local timing = {
        restart = tr("重启生效", "Restart"),
        save = tr("保存生效", "On save"),
        open = tr("下次打开", "Next open"),
        preview = tr("即时预览", "Preview"),
      }
      info = info .. "    ·    " .. timing[field.when]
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
            "Tab 分类   / 搜索   * 非默认   r 还原   R 重置全部   m 维护",
            "Tab category   / search   * changed   r reset   R reset all   m tools"
          ),
        message and "DiagnosticInfo" or "Comment"
      )
      add(
        theme_choices and tr("s 保存全部设置   Esc 取消预览", "s save all settings   Esc cancel preview")
          or choosing and tr("Enter 选择   Esc 取消", "Enter select   Esc cancel")
          or wide() and tr(
            "Enter 修改   ← → 跳转   s 保存   q 返回",
            "Enter edit   ← → switch panes   s save   q back"
          )
          or tr(
            "Enter 修改   ← → 切换分类   s 保存   q 返回",
            "Enter edit   ← → categories   s save   q back"
          ),
        "Title"
      )
    end
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for line, hl in pairs(marks) do
      api.nvim_buf_set_extmark(buf, ns, line - 1, 0, { line_hl_group = hl })
    end
    for line, a in pairs(accents) do
      if a.left then
        api.nvim_buf_set_extmark(buf, ns, line - 1, 1, { end_col = a.split - 4, hl_group = a.left })
      end
      if a.right then
        api.nvim_buf_set_extmark(buf, ns, line - 1, a.split, { end_col = #lines[line], hl_group = a.right })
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
    local layout_changed, restart = false, false
    for _, f in ipairs(schema.items) do
      if draft[f.key] ~= before[f.key] then
        layout_changed = layout_changed or f.when == "open"
        restart = restart or f.when == "restart"
      end
    end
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
    message = restart and tr("已保存 · 部分设置重启后生效", "Saved · Restart to apply all changes")
      or layout_changed and tr("已保存 · 布局偏好下次打开时生效", "Saved · Layout applies on next open")
      or tr("已保存", "Saved")
    if leave then
      close()
    else
      render()
    end
  end
  local function locked(f)
    return system_owned(f) or (f.key == "locale" and (not lang or vim.env.LAZYVIM_LANGUAGE))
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
    if action.key == "i" or action.key == "e" then
      local importing = action.key == "i"
      local transfer = require("windvim.settings.transfer")
      vim.ui.input({
        prompt = importing and tr("导入偏好到草稿", "Import into draft")
          or tr("导出当前偏好", "Export preferences"),
        completion = "file",
        default = vim.fn.expand("~") .. "/windvim-settings.json",
      }, function(path)
        if not valid() or not path or path == "" then
          return
        end
        path = vim.fs.normalize(path)
        local ok, result = pcall(importing and transfer.import or transfer.export, path, draft)
        if not ok then
          message = tostring(result)
        elseif importing then
          session.restore()
          for k, v in pairs(result) do
            if not locked(schema.by_key[k]) then
              draft[k] = v
            end
          end
          group, index, sidebar = 1, 1, false
          message = tr("已导入草稿 · 按 s 保存，q 放弃", "Imported draft · s save, q discard")
        else
          message = tr("已导出到 ", "Exported to ") .. path
        end
        render()
      end)
    elseif vim.tbl_contains({ "d", "u", "b", "r" }, action.key) then
      if pending then
        return
      end
      if action.key ~= "d" and count() > 0 then
        message = tr("请先保存或放弃修改", "Save or discard edits first")
        return
      end
      page, report, pending, index = nil, nil, true, 1
      require("windvim.maintenance").scan(function(result)
        if not valid() then
          return
        end
        page, report, pending = nil, result, false
        render()
        if not managing() or count() > 0 or action.key == "d" or api.nvim_get_current_win() ~= win then
          return
        end
        if action.key ~= "r" and #result.errors + #result.dirty > 0 then
          return
        end
        local run = page.actions[action.key].run
        close()
        run()
      end)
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
    elseif f.toggle ~= nil then
      local v = draft[f.key]
      if v == "auto" then
        v = f.toggle
      end
      change(f, not v)
    elseif f.range then
      local r = f.range
      vim.ui.input({
        prompt = schema.text(f.name) .. " (" .. r.min .. "–" .. r.max .. r.unit .. ")",
        default = draft[f.key] == "auto" and "" or tostring(draft[f.key]),
      }, function(input)
        if not valid() or input == nil then
          return
        end
        local n = tonumber(input)
        if schema.option(f, n) then
          change(f, n)
        else
          message = tr("请输入范围内的整数", "Enter an integer in range")
        end
        render()
      end)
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
        if choosing and vim.tbl_contains({ "m", "<Tab>", "h", "l", "<Left>", "<Right>" }, key) then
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
  map({ "u", "b", "d", "i", "e" })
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
  local function jump(delta)
    local total = choosing and #(theme_choices or rows[index].options) or sidebar and #schema.groups or #rows
    local pos = choosing or sidebar and group or index
    if total > 0 then
      move(math.min(total, math.max(1, pos + delta)) - pos)
    end
  end
  map({ "gg" }, function()
    jump(-math.huge)
  end)
  map({ "G" }, function()
    jump(math.huge)
  end)
  map({ "<C-d>" }, function()
    jump(math.max(1, math.floor(visible / 2)))
  end)
  map({ "<C-u>" }, function()
    jump(-math.max(1, math.floor(visible / 2)))
  end)
  map({ "*" }, function()
    if choosing then
      return
    end
    if query == "" then
      search_origin = index
    end
    if query == "*" then
      index, query = search_origin or 1, ""
    else
      index, query = 1, "*"
    end
    sidebar = false
  end)
  local function mouse(delta)
    local pos = vim.fn.getmousepos()
    if pos.winid ~= win then
      return
    end
    local target = hit[pos.line]
    if not target then
      return
    end
    local left = wide() and pos.wincol <= divider + 1
    if left and choosing then
      cancel_choice()
    end
    sidebar = left
    if delta then
      jump(delta)
    elseif left and target.category then
      category(target.category - group)
    elseif not left and target.item then
      if choosing then
        choosing = target.item
      else
        index = target.item
      end
      edit(rows[index])
    end
  end
  map({ "<LeftMouse>" }, function()
    mouse()
  end)
  map({ "<ScrollWheelDown>" }, function()
    mouse(3)
  end)
  map({ "<ScrollWheelUp>" }, function()
    mouse(-3)
  end)
  local events = api.nvim_create_augroup("WindVimSettings", { clear = true })
  api.nvim_create_autocmd("VimResized", {
    group = events,
    callback = function()
      if valid() then
        api.nvim_win_set_config(win, layout.window())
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
