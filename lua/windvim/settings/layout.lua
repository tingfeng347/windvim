local M = {}
function M.fit(text, width)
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
function M.window()
  -- Match the centered lazy.nvim and LazyVim Extras floats.
  local w = math.max(1, math.floor(vim.o.columns * 0.8))
  local h = math.max(1, math.floor(vim.o.lines * 0.8))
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
return M
