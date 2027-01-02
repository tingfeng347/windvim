local M = {}
local maintenance = require("windvim.maintenance")

local function t(zh, en)
  local lang = package.loaded.lazyvim_i18n
  return lang and lang.get_locale() == "en" and en or zh
end

local function safely(fn)
  local ok, err = pcall(fn)
  if not ok then
    vim.notify(t("操作已停止 · ", "Stopped · ") .. tostring(err), vim.log.levels.ERROR)
  end
end

local function confirm(message, fn)
  vim.ui.select({ t("取消", "Cancel"), t("继续", "Continue") }, { prompt = message }, function(_, index)
    if index == 2 then
      safely(fn)
    end
  end)
end

local function repair(report)
  if #report.dirty == 0 then
    vim.notify(t("没有需要暂存的改动", "No changes to stash"))
    return
  end
  local choices = vim.deepcopy(report.dirty)
  if #choices > 1 then
    table.insert(choices, { name = t("全部插件", "All plugins") })
  end
  vim.ui.select(choices, {
    prompt = t("选择要修复的插件", "Choose a plugin to repair"),
    format_item = function(item)
      return item.name
    end,
  }, function(choice)
    if not choice then
      return
    end
    confirm(
      choice.name
        .. t(" · 将本地修改和未跟踪文件移入 Git stash？", " · Stash changes and untracked files?"),
      function()
        for _, item in ipairs(choice.head and { choice } or report.dirty) do
          local id = maintenance.repair(item)
          vim.notify(item.name .. " · git stash apply --index " .. id)
        end
        M.open()
      end
    )
  end)
end

local function update(path)
  maintenance.scan(function(report)
    safely(function()
      maintenance.update(path, report)
    end)
  end)
end

local function change(report, rollback)
  if #report.errors + #report.dirty > 0 then
    vim.notify(
      t("请先处理列表中的异常或本地改动", "Resolve issues and local changes first"),
      vim.log.levels.WARN
    )
    return
  end
  if not rollback then
    confirm(t("创建快照并更新已安装的插件？", "Snapshot and update installed plugins?"), function()
      update()
    end)
    return
  end
  local files = maintenance.snapshots()
  if #files == 0 then
    vim.notify(t("还没有版本快照", "No snapshots yet"))
    return
  end
  vim.ui.select(files, {
    prompt = t("恢复插件版本 · 完成后请重启", "Restore plugin versions · Restart afterwards"),
    format_item = function(file)
      local stamp = vim.fn.fnamemodify(file, ":t")
      return (stamp:gsub("^(%d%d%d%d)(%d%d)(%d%d)%-(%d%d)(%d%d)(%d%d).*", "%1-%2-%3  %4:%5:%6"))
    end,
  }, function(file)
    if file then
      confirm(t("保存当前快照并回滚？", "Snapshot current versions and restore?"), function()
        update(file)
      end)
    end
  end)
end

-- The management page shares the preferences window and its draft.
function M.open()
  require("windvim.settings.ui").open(true)
end

function M.page(report, pending)
  local checked = report ~= nil
  report = report or { total = vim.tbl_count(require("lazy.core.config").plugins), errors = {}, dirty = {} }
  local v = vim.version()
  local info = ("Neovim %d.%d.%d   ·   %d %s   ·   %d %s"):format(
    v.major,
    v.minor,
    v.patch,
    report.total,
    t("个插件", "plugins"),
    #maintenance.snapshots(),
    t("份快照", "snapshots")
  )
  local clean = checked and #report.errors + #report.dirty == 0
  local status = pending and t("正在检查 Git 工作区…", "Checking Git worktrees…")
    or not checked and t("按 d 检查 Git 工作区", "Press d to check Git worktrees")
    or clean and t("✓ 未发现 Git 工作区冲突", "✓ No Git working tree conflicts")
    or t("! 有本地改动或仓库异常，更新已暂停", "! Changes or repository errors block updates")
  local missing = {}
  for _, tool in ipairs({ "git", "rg", "fd", "curl", "tar" }) do
    if vim.fn.executable(tool) == 0 then
      table.insert(missing, tool)
    end
  end
  local rows = {
    {
      key = "u",
      label = t("更新插件并保留快照", "Update plugins with snapshot"),
      run = function()
        change(report, false)
      end,
    },
    {
      key = "r",
      label = t("备份并修复本地改动", "Stash local changes"),
      run = function()
        repair(report)
      end,
    },
    {
      key = "b",
      label = t("从快照回滚", "Restore snapshot"),
      run = function()
        change(report, true)
      end,
    },
    {
      key = "l",
      label = t("插件管理", "Plugin manager"),
      run = function()
        vim.cmd("Lazy")
      end,
    },
    {
      key = "h",
      label = t("环境诊断", "Health checks"),
      run = function()
        vim.cmd("checkhealth")
      end,
    },
    { key = "i", label = t("导入偏好到草稿", "Import preferences into draft") },
    { key = "e", label = t("导出当前偏好", "Export preferences") },
    { key = "d", label = t("重新检查", "Refresh") },
  }
  if #missing > 0 then
    status = status .. " · " .. t("缺少工具 ", "Missing ") .. table.concat(missing, ", ")
  end
  local function issue(label)
    table.insert(rows, { label = label:gsub("[\r\n]+", " "), hl = "DiagnosticWarn" })
  end
  for _, err in ipairs(report.errors) do
    issue(err)
  end
  for _, item in ipairs(report.dirty) do
    for _, file in ipairs(item.changes) do
      issue(item.name .. "  " .. file)
    end
  end
  local actions = {}
  for _, row in ipairs(rows) do
    if row.key then
      actions[row.key] = row
    end
  end
  return { actions = actions, rows = rows, info = info, status = status, ok = clean and #missing == 0 }
end
return M
