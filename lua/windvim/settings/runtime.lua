local store = require("windvim.settings.store")
local M = {}

-- Keep plugin defaults (including functions and false) unless explicitly overridden.
function M.value(key, fallback)
  local v = store.get(key)
  if v == "auto" then
    return fallback
  end
  return v
end

function M.start()
  for _, key in ipairs({
    "editor.cursorline",
    "editor.list",
    "editor.scrolloff",
    "editor.sidescrolloff",
    "editor.smoothscroll",
    "indent.shiftwidth",
    "indent.tabstop",
    "indent.expandtab",
    "indent.autoindent",
    "search.ignorecase",
    "search.smartcase",
    "search.hlsearch",
    "search.wrapscan",
    "search.splitright",
    "search.splitbelow",
  }) do
    local v = M.value(key)
    if v ~= nil then
      vim.opt[key:match("%.(.+)")] = v
    end
  end
  local col = M.value("editor.column")
  if col then
    vim.opt.colorcolumn = col == 0 and "" or tostring(col)
  end
  local cursor = M.value("ui.cursor")
  if cursor then
    vim.o.guicursor = "a:" .. cursor
  end
  vim.o.winborder = M.value("ui.border", vim.o.winborder)
  vim.o.laststatus = M.value("ui.status", vim.o.laststatus)
  if M.value("ui.tabs") == 0 then
    vim.o.showtabline = 0
  end
  if M.value("cmp.pairs") ~= nil then
    vim.g.minipairs_disable = not M.value("cmp.pairs")
  end
end

function M.terminal(bottom)
  local cwd = M.value("terminal.cwd", "root")
  local dir
  if cwd == "file" and vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
    dir = vim.fn.expand("%:p:h")
  elseif cwd ~= "cwd" then
    dir = LazyVim.root()
  end
  local height = M.value("terminal.height")
  return { cwd = dir, win = bottom and height and { height = height / 100 } or nil }
end

function M.shell()
  local shell = M.value("terminal.shell")
  if shell and vim.fn.executable(shell) == 1 then
    return shell
  end
end

return M
