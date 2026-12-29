-- GoTTY renders on a browser machine that may not have the host's Nerd Font.
-- Limit automatic detection to a direct GoTTY launch (Nvim may fork its TUI).
local function plain_text()
  if vim.env.WINDVIM_NERD_FONT then
    return vim.env.WINDVIM_NERD_FONT == "0"
  end
  if vim.env.TERM ~= "xterm-256color" then
    return false
  end
  local pid = vim.uv.os_getppid()
  for _ = 1, 2 do
    local ok, proc = pcall(vim.api.nvim_get_proc, pid)
    if not ok or not proc then
      return false
    end
    if proc.name == "gotty" then
      return true
    end
    if proc.name ~= "nvim" then
      return false
    end
    pid = proc.ppid
  end
  return false
end

if not plain_text() then
  return {}
end

return {
  { "nvim-mini/mini.icons", optional = true, opts = { style = "ascii" } },
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      for _, entry in ipairs(opts.dashboard.preset.keys) do
        entry.icon = ""
      end
    end,
  },
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        show_buffer_icons = false,
        buffer_close_icon = "×",
        close_icon = "×",
        modified_icon = "*",
        left_trunc_marker = "<",
        right_trunc_marker = ">",
      },
    },
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options.icons_enabled = false
      opts.options.component_separators = "|"
      opts.options.section_separators = ""
      opts.sections.lualine_c = {
        { "diagnostics", symbols = { error = "E:", warn = "W:", info = "I:", hint = "H:" } },
        { "filename", path = 1 },
      }
      opts.sections.lualine_z = {
        function()
          return os.date("%R")
        end,
      }
    end,
  },
}
