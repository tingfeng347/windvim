return {
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      -- Match the separate nvim configuration. The background stays
      -- transparent; focus is differentiated by text colour and weight.
      opts.options.always_show_bufferline = true
      opts.options.close_command = function(n)
        Snacks.bufdelete(n)
      end
      opts.options.right_mouse_command = function(n)
        Snacks.bufdelete(n)
      end
      opts.options.tab_size = 20
      opts.options.separator_style = "thin"
      -- Keep Bufferline's stock tab layout, without a visible active marker.
      opts.options.indicator = { style = "none" }
      opts.options.show_buffer_icons = true
      opts.options.show_tab_indicators = true
      opts.options.show_buffer_close_icons = true
      opts.options.diagnostics = "nvim_lsp"
      opts.options.diagnostics_indicator = function(count)
        return "(" .. count .. ")"
      end
      opts.options.numbers = nil
      opts.options.max_name_length = 20
      opts.options.max_prefix_length = 13

      -- catppuccin's bufferline theme is provided as a function (lazily
      -- resolved by bufferline), not a plain table. Resolve it here and layer
      -- the overrides below on top so the custom colors always win.
      local base_highlights = opts.highlights
      opts.highlights = function()
        local palette = require("windvim.palette")
        if not (vim.g.colors_name or ""):match("^catppuccin%-") then
          return {}
        end
        local base = {}
        if type(base_highlights) == "function" then
          base = vim.tbl_deep_extend("force", base, base_highlights())
        elseif base_highlights then
          base = vim.tbl_deep_extend("force", base, base_highlights)
        end
        if not palette.managed() then
          return base
        end
        local c = palette.get()
        return vim.tbl_deep_extend("force", base, {
          fill = { bg = c.bg },
          background = { fg = c.muted, bg = c.bg },
          buffer = { fg = c.muted, bg = c.bg },
          buffer_visible = { fg = c.light and c.muted or c.separator, bg = c.bg },
          buffer_selected = { fg = c.text, bg = c.bg, bold = true, italic = true },
          separator = { fg = c.separator, bg = c.bg },
          separator_visible = { fg = c.separator, bg = c.bg },
          separator_selected = { fg = c.separator, bg = c.bg },
          -- Bufferline renders this cell above the Explorer split once a
          -- buffer tab exists. Its default opaque background creates a dark
          -- cap at the top of the sidebar separator.
          offset_separator = { fg = c.separator, bg = c.bg },
          close_button = { fg = c.light and c.border or c.separator, bg = c.bg },
          close_button_visible = { fg = c.light and c.border or c.separator, bg = c.bg },
          close_button_selected = { fg = c.headings[1], bg = c.bg },
          modified = { fg = c.headings[2], bg = c.bg },
          modified_visible = { fg = c.headings[2], bg = c.bg },
          modified_selected = { fg = c.headings[2], bg = c.bg },
          -- When focus leaves the buffer, Bufferline renders this empty cell
          -- before the tab. Keep its background transparent.
          indicator_visible = { bg = c.bg },
          indicator_selected = { fg = c.headings[2], bg = c.bg, bold = true, italic = true },
        })
      end
    end,
  },
}
