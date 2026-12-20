-- Match complete UI messages within their source. Never translate arbitrary
-- words inside diagnostics, paths, code blocks or tool output.
local M = {}

local titles = {
  Notify = "通知",
  Notification = "通知",
  Messages = "消息",
  Error = "错误",
  Warning = "警告",
  ["Snacks Picker"] = "Snacks 选择器",
  ["LazyVim Roots"] = "LazyVim 项目根目录",
  ["LazyFormat (enabled)"] = "自动格式化（已启用）",
  ["LazyFormat (disabled)"] = "自动格式化（已禁用）",
}
local snacks = {
  ["No results"] = "没有匹配结果",
  ["No picker to resume"] = "没有可恢复的选择器",
  ["No file under cursor"] = "光标处没有文件",
  ["No more references"] = "没有更多引用",
  ["No scope in range"] = "选区内没有可用的作用域",
  ["Only open buffers can be deleted"] = "只能删除已打开的缓冲区",
  ["No git remotes found"] = "未找到 Git 远程仓库",
  ["No branch or commit found"] = "未找到分支或提交",
  ["Cannot delete the current branch."] = "无法删除当前分支。",
  ["Can't restore this change"] = "无法还原此更改",
  ["Can't stage/unstage this change"] = "无法暂存或取消暂存此更改",
  ["No files selected to move. Renaming instead."] = "未选择要移动的文件，已切换到重命名。",
  ["Profiler is already enabled"] = "性能分析已启用",
  ["Profiler is not enabled"] = "性能分析尚未启用",
  ["Profiler is already loaded"] = "性能分析已加载",
  ["No LSP configurations found?"] = "未找到 LSP 配置",
}
local messages = {
  Snacks = snacks,
  ["Snacks Picker"] = snacks,
  LazyVim = {
    ["No formatter available"] = "没有可用的格式化工具",
    ["File not found"] = "未找到文件",
    ["Welcome to LazyVim!"] = "欢迎使用 LazyVim！",
    ["Installing `tree-sitter-cli` with `mason.nvim`..."] = "正在通过 `mason.nvim` 安装 `tree-sitter-cli`…",
    ["Installed `tree-sitter-cli` with `mason.nvim`."] = "已通过 `mason.nvim` 安装 `tree-sitter-cli`。",
  },
  Sidekick = {
    ["Nothing to send."] = "没有可发送的内容。",
    ["No tools match the given filter"] = "没有符合筛选条件的工具",
    ["No valid picker found"] = "未找到可用的选择器",
  },
}
local status = { enabled = "已启用", disabled = "已禁用", inherit = "继承全局设置" }
local scope = { global = "全局", buffer = "当前缓冲区" }
local function format_line(line)
  if line == "# Status" then
    return "# 格式化状态"
  end
  if line == "***No formatters available for this buffer.***" then
    return "***当前缓冲区没有可用的格式化工具。***"
  end
  local box, key, state = line:match("^(%- %[[ x]%] )(%a+) %*%*(%a+)%*%*$")
  if scope[key] and status[state] then
    return box .. scope[key] .. " **" .. status[state] .. "**"
  end
  return (line:gsub("^(# .+) %*%*%*%(active%)%*%*%*$", "%1 ***(使用中)***"))
end

local tree = {
  ["All parsers are already installed"] = "所有解析器均已安装",
  ["All parsers are up-to-date"] = "所有解析器均已是最新版本",
  ["Compiling parser"] = "正在编译解析器",
  ["Installing parser"] = "正在安装解析器",
  ["Language installed"] = "解析器已安装",
  ["Language uninstalled"] = "解析器已卸载",
}
local function tree_line(line)
  local prefix, body = line:match("^(%[nvim%-treesitter[/%w_%-]*%]: )(.+)$")
  if not prefix then
    return line
  end
  return prefix
    .. (
      tree[body]
      or body
        :gsub("^Installed (%d+/%d+) languages$", "已安装 %1 个解析器")
        :gsub("^Uninstalled (%d+/%d+) languages$", "已卸载 %1 个解析器")
        :gsub("^Downloading (tree%-sitter%-%S+)%.%.%.$", "正在下载 %1…")
    )
end

local function translate_body(title, msg)
  local known = messages[title]
  if known and known[msg] then
    return known[msg]
  end
  if title == "LazyFormat (enabled)" or title == "LazyFormat (disabled)" then
    return (msg:gsub("[^\n]+", format_line))
  elseif title == "Messages" and msg:match("^%[nvim%-treesitter") then
    return (msg:gsub("[^\n]+", tree_line))
  elseif title == "mason.nvim" then
    return (
      msg
        :gsub("^(%S+) was successfully installed%.$", "已安装 %1。")
        :gsub("^(%S+) was successfully uninstalled%.$", "已卸载 %1。")
        :gsub("^(%S+) failed to install%.$", "%1 安装失败。")
        :gsub("^Successfully updated (%d+) registr%a+%.$", "已更新 %1 个软件源。")
        :gsub("^Failed to update registries: (.+)$", "更新软件源失败，%1")
    )
  elseif title == "mason-lspconfig.nvim" then
    return (
      msg
        :gsub("^(%[mason%-lspconfig%.nvim%] )installing (%S+)$", "%1正在安装 %2")
        :gsub("^(%[mason%-lspconfig%.nvim%] )(%S+) was successfully installed$", "%1已安装 %2")
        :gsub(
          "^(%[mason%-lspconfig%.nvim%] )failed to install (%S+)%. Installation logs are available in :Mason and :MasonLog$",
          "%1安装 %2 失败，请用 :Mason 或 :MasonLog 查看日志"
        )
    )
  elseif known == snacks then
    return (
      msg
        :gsub("^No results found for (`[^`]+`)$", "%1 没有匹配结果")
        :gsub(
          "^Terminal exited with code (%d+)%.\nCheck for any errors%.$",
          "终端已退出，退出码为 %1。\n请检查错误信息。"
        )
        :gsub("^Failed to rename file: (`[^`]+`)$", "无法重命名文件 %1")
        :gsub("^Yanked to register (`.`):\n(```.*)$", "已复制到寄存器 %1\n%2")
        :gsub("^Stash applied: (`[^`]+`)$", "已应用暂存记录 %1")
        :gsub("^Created Branch (`[^`]+`)$", "已创建分支 %1")
        :gsub("^Deleted Branch (`[^`]+`)$", "已删除分支 %1")
        :gsub("^Live search is not supported for (`[^`]+`)$", "%1 不支持实时搜索")
    )
  elseif title == "Sidekick" then
    return (
      msg
        :gsub("^Attached to (`[^`]+`)$", "已连接到 %1")
        :gsub("^Detached from (`[^`]+`)$", "已断开与 %1 的连接")
    )
  end
  return msg
end

function M.translate(title, msg, tr)
  local action, name = msg:match("^(%a+) %*%*(.-)%*%*$")
  if name and title == name and (action == "Enabled" or action == "Disabled") then
    local label = tr(name, "keymaps")
    return label, (action == "Enabled" and "已启用" or "已禁用") .. " **" .. label .. "**"
  end
  return titles[title] or title, translate_body(title, msg)
end
return M
