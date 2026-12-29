local runtime = require("windvim.settings.runtime")
local get = runtime.value

local function assign(opts, key, value)
  if value ~= nil then
    opts[key] = value
  end
end

return {
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      for _, name in ipairs({ "indent", "scroll" }) do
        local v = get("ui." .. name)
        if v ~= nil then
          opts[name] = vim.tbl_extend("force", type(opts[name]) == "table" and opts[name] or {}, { enabled = v })
        end
      end
      local n = opts.notifier or {}
      opts.notifier = n
      assign(n, "timeout", get("notify.timeout"))
      if get("notify.position") then
        n.top_down = get("notify.position") == "top"
      end
      if get("notify.level") then
        n.level = vim.log.levels[get("notify.level")]
      end
      local d = opts.dashboard
      if get("home.keys") == "compact" then
        d.preset.keys = vim.tbl_filter(function(k)
          return vim.tbl_contains({ "f", "n", "r", "w", "q" }, k.key)
        end, d.preset.keys)
      end
    end,
  },
  {
    "akinsho/bufferline.nvim",
    cond = get("ui.tabs") ~= 0,
    opts = function(_, opts)
      if get("ui.tabs") then
        opts.options.always_show_bufferline = get("ui.tabs") == 2
      end
    end,
  },
  { "nvim-lualine/lualine.nvim", cond = get("ui.status") ~= 0 },
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      local c = opts.completion
      assign(c.menu, "auto_show", get("cmp.menu"))
      assign(c.menu, "auto_show_delay_ms", get("cmp.delay"))
      c.documentation = c.documentation or {}
      assign(c.documentation, "auto_show", get("cmp.docs"))
      assign(c.documentation, "auto_show_delay_ms", get("cmp.docdelay"))
      if get("cmp.brackets") ~= nil then
        c.accept = c.accept or {}
        c.accept.auto_brackets = c.accept.auto_brackets or {}
        c.accept.auto_brackets.enabled = get("cmp.brackets")
      end
      if get("cmp.tab") == false then
        opts.keymap["<Tab>"] = { "snippet_forward", "fallback" }
      end
      if get("ai.copilot") == false then
        opts.sources.default = vim.tbl_filter(function(v)
          return v ~= "copilot"
        end, opts.sources.default)
      end
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local d = opts.diagnostics
      assign(d, "update_in_insert", get("diag.update_in_insert"))
      for _, k in ipairs({ "virtual_text", "signs", "underline" }) do
        local v = get("diag." .. k, d[k])
        if v ~= false and get("diag.level") then
          v = type(v) == "table" and v or {}
          v.severity = { min = vim.diagnostic.severity[get("diag.level")] }
        end
        d[k] = v
      end
    end,
  },
  {
    "lewis6991/gitsigns.nvim",
    opts = function(_, opts)
      for _, k in ipairs({ "signcolumn", "numhl", "current_line_blame" }) do
        assign(opts, k, get("git." .. k))
      end
      if get("git.delete") then
        for _, signs in ipairs({ opts.signs, opts.signs_staged }) do
          signs.delete.text = get("git.delete")
          signs.topdelete.text = get("git.delete")
        end
      end
      if get("git.delay") then
        opts.current_line_blame_opts = opts.current_line_blame_opts or {}
        opts.current_line_blame_opts.delay = get("git.delay")
      end
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = function(_, opts)
      assign(opts, "enabled", get("md.enabled"))
      for _, k in ipairs({ "code", "pipe_table", "checkbox" }) do
        if get("md." .. k) ~= nil then
          opts[k] = opts[k] or {}
          opts[k].enabled = get("md." .. k)
        end
      end
      local style = get("md.heading")
      if style then
        opts.heading.enabled = style ~= "raw"
        if style ~= "raw" then
          opts.heading.width = style
        end
      end
      if get("md.source") == false then
        opts.render_modes = { "n", "c", "t", "i" }
        opts.anti_conceal.enabled = false
      end
    end,
  },
  {
    "folke/noice.nvim",
    opts = function(_, opts)
      if get("notify.cmdline") then
        opts.cmdline = opts.cmdline or {}
        opts.cmdline.view = get("notify.cmdline")
      end
    end,
  },
  {
    "folke/which-key.nvim",
    opts = function(_, opts)
      assign(opts, "delay", get("notify.delay"))
    end,
  },
}
