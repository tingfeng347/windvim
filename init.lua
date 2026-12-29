require("windvim.terminal_background").setup()
local settings = require("windvim.settings.store")
local theme = settings.get("appearance.theme")
if theme == "light" or theme == "dark" then
  vim.o.background = theme
end

vim.api.nvim_create_user_command("WindVimSettings", function()
  require("windvim.settings.ui").open()
end, { desc = "WindVim Settings" })

vim.api.nvim_create_user_command("WindVim", function()
  require("windvim.center").open()
end, { desc = "WindVim Manager" })

-- Draw WindVim before doing any network work on an interactive first launch.
if not require("windvim.first_run").start() then
  require("config.lazy")
end
