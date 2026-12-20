-- Neovim updates the English PopUp entries on MenuPopup (URL, LSP and
-- diagnostics). Keep those targets intact and mirror their current state
-- after the native callback. Avoid :menutrans clear, which is global.
local M = {}
local chinese = {
  ["Open in web browser"] = "在浏览器中打开",
  Inspect = "检查",
  ["Go to definition"] = "跳转到定义",
  ["Show Diagnostics"] = "显示诊断",
  ["Show All Diagnostics"] = "显示全部诊断",
  ["Configure Diagnostics"] = "配置诊断",
  Cut = "剪切",
  Copy = "复制",
  Paste = "粘贴",
  Delete = "删除",
  ["Select All"] = "全选",
  ["How-to disable mouse"] = "鼠标教程",
}
local english = { ["How-to disable mouse"] = "Mouse Tutorial" }
local labels
local contextual = {
  ["Open in web browser"] = true,
  ["Go to definition"] = true,
  ["Show Diagnostics"] = true,
  ["Show All Diagnostics"] = true,
  ["Configure Diagnostics"] = true,
}
local copies = {}
local hook

local function set_enabled(mode, path, enabled)
  vim.cmd(("%smenu %s %s"):format(mode, enabled and "enable" or "disable", path))
end

local function add_entries()
  local names = vim.fn.menu_info("PopUp").submenus or {}
  for _, name in ipairs(names) do
    local label = labels[name]
    if label and not vim.tbl_contains(names, label) then
      local path = "PopUp." .. vim.fn.escape(name, " ")
      local target = "PopUp." .. vim.fn.escape(label, " ")
      for _, mode in ipairs({ "n", "x", "s", "o", "i", "c" }) do
        local info = vim.fn.menu_info("PopUp." .. name, mode)
        if info.rhs then
          local cmd = mode .. (info.noremenu and "noremenu" or "menu")
          local flags = (info.silent and "<silent> " or "") .. (info.script and "<script> " or "")
          local rhs = info.rhs
          if name == "How-to disable mouse" then
            -- Preserve Neovim's mode-specific prefix/suffix and any custom action.
            rhs = rhs:gsub("<Cmd>help disable%-mouse<CR>", "<Cmd>help windvim-mouse<CR>")
          end
          vim.cmd(("%s %s500.%d %s %s"):format(cmd, flags, info.priority, target, rhs:gsub("|", "<Bar>")))
          copies[#copies + 1] = { name = name, path = path, target = target, mode = mode, enabled = info.enabled }
          if not contextual[name] then
            set_enabled(mode, target, info.enabled)
            set_enabled(mode, path, false)
          end
        end
      end
    end
  end
end

local function show()
  if not next(copies) then
    add_entries()
  end
  for _, item in ipairs(copies) do
    if contextual[item.name] then
      local info = vim.fn.menu_info("PopUp." .. item.name, item.mode)
      item.enabled = info.enabled
      set_enabled(item.mode, item.target, info.enabled)
      set_enabled(item.mode, item.path, false)
    end
  end
end

function M.refresh(locale)
  local next_labels = locale and (locale == "zh_CN" and chinese or english)
  if next_labels == labels then
    return
  end
  if hook then
    vim.api.nvim_del_autocmd(hook)
    hook = nil
    for _, item in ipairs(copies) do
      vim.cmd(item.mode .. "unmenu " .. item.target)
      set_enabled(item.mode, item.path, item.enabled)
    end
    copies = {}
  end
  labels = next_labels
  if labels then
    hook = vim.api.nvim_create_autocmd("MenuPopup", { callback = show, desc = "WindVim context menu" })
  end
end

return M
