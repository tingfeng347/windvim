-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Keep terminal actions together under <leader>t.
vim.keymap.del("n", "<leader>ft")
vim.keymap.del("n", "<leader>fT")
local runtime = require("windvim.settings.runtime")
local function terminal_opts()
  local opts = runtime.terminal(true)
  opts.shell = runtime.shell()
  return opts
end
vim.keymap.set({ "n", "t" }, "<C-/>", function()
  Snacks.terminal.focus(nil, terminal_opts())
end, { desc = "Terminal (Root Dir)" })
vim.keymap.set("n", "<leader>tt", function()
  Snacks.terminal(nil, terminal_opts())
end, { desc = "Bottom Terminal (Root Dir)" })
vim.keymap.set("n", "<leader>tT", function()
  local opts = terminal_opts()
  opts.cwd = nil
  Snacks.terminal(nil, opts)
end, { desc = "Bottom Terminal (cwd)" })

vim.keymap.set("n", "<leader>uC", function()
  require("windvim.settings.ui").open(false, true)
end, { desc = "Colorschemes" })
