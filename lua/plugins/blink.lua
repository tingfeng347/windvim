return {
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      -- Keep LazyVim's Enter preset and Tab fallbacks outside the menu.
      opts.keymap = opts.keymap or {}
      opts.keymap["<Tab>"] = {
        function(cmp)
          return cmp.is_menu_visible() and cmp.select_and_accept()
        end,
        "snippet_forward",
        LazyVim.cmp.map({ "ai_nes", "ai_accept" }),
        "fallback",
      }

      opts.completion = opts.completion or {}
      opts.completion.menu = opts.completion.menu or {}

      local function below_cmdline()
        local pos
        if vim.g.ui_cmdline_pos ~= nil then
          pos = { vim.g.ui_cmdline_pos[1] - 1, vim.g.ui_cmdline_pos[2] }
        else
          local height = (vim.o.cmdheight == 0) and 1 or vim.o.cmdheight
          pos = { vim.o.lines - height, 0 }
        end
        pos[1] = pos[1] + 1
        return pos
      end

      opts.completion.menu.cmdline_position = below_cmdline
    end,
  },
}
