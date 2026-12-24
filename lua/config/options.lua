-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- Give floating UIs (including Mason) a consistent outer frame unless a
-- plugin explicitly chooses a different border style.
vim.o.winborder = "rounded"

if vim.fn.has("win32") == 1 and vim.fn.executable("pwsh") == 1 then
  -- Quote the executable because PowerShell is normally under Program Files.
  vim.o.shell = '"' .. vim.fn.exepath("pwsh") .. '"'
  vim.o.shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command "
    .. "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
    .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';$PSStyle.OutputRendering='PlainText';"
  vim.o.shellpipe = "> %s 2>&1"
  vim.o.shellredir = "> %s 2>&1"
  vim.o.shellquote = ""
  vim.o.shellxquote = ""
  vim.o.shelltemp = false
end

require("windvim.settings.apply").setup()
