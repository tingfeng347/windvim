-- Make LazyVim use the same colorscheme and code highlighting as nvim.
-- Reference: ~/.config/nvim/lua/modules/configs/ui/catppuccin.lua
return {
  -- Follow the editor background, including the LazyVim <leader>ub toggle.
  -- Load the plugin's lua module directly instead of `:colorscheme catppuccin`,
  -- because a system-installed catppuccin.vim on the nvim runtimepath would
  -- otherwise hijack the colorscheme command (so the plugin's styles and
  -- highlight_overrides below would never apply).
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("windvim.settings.themes").start()
      end,
    },
  },
  -- Mirror nvim's catppuccin setup for code highlighting only.
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = function(_, opts)
      opts.background = { light = "latte", dark = "mocha" }
      opts.flavour = "auto"
      opts.color_overrides = vim.tbl_deep_extend("force", opts.color_overrides or {}, {
        latte = require("windvim.palette").latte_accents,
      })
      opts.integrations = vim.tbl_deep_extend("force", opts.integrations or {}, {
        semantic_tokens = true,
      })
      local function windvim_highlights(cp)
        -- nvim runs an older catppuccin whose treesitter/syntax mappings
        -- differ from this newer version. Pin every code group that differs
        -- to nvim's exact colors and attributes.
        return {
          -- Keep styles local to Latte and Mocha. opts.styles applies to every flavour.
          Boolean = { fg = cp.peach, style = { "bold", "italic" } },
          Function = { fg = cp.blue, style = { "bold" } },
          Conditional = { fg = cp.mauve, style = { "bold" } },
          Repeat = { fg = cp.mauve, style = { "bold" } },
          Operator = { fg = cp.sky, style = { "bold" } },
          Exception = { fg = cp.mauve, style = { "italic" } },
          Include = { fg = cp.mauve, style = { "italic" } },
          ["@function.builtin"] = { fg = cp.peach, style = { "bold" } },
          ["@keyword.export"] = { fg = cp.mauve, style = { "italic" } },
          Identifier = { fg = cp.text },
          Keyword = { fg = cp.maroon, style = { "italic" } },
          Delimiter = { fg = cp.teal },

          ["@keyword.return"] = { fg = cp.pink, style = {} },
          ["@error.c"] = { fg = cp.none, style = {} },
          ["@error.cpp"] = { fg = cp.none, style = {} },

          ["@keyword"] = { fg = cp.maroon, style = { "italic" } },
          ["@keyword.function"] = { fg = cp.maroon, style = { "italic" } },
          ["@keyword.type"] = { fg = cp.maroon, style = { "italic" } },
          ["@keyword.operator"] = { fg = cp.sky, style = { "bold" } },
          ["@keyword.import"] = { fg = cp.teal, style = { "italic" } },
          ["@keyword.exception"] = { fg = cp.peach, style = { "italic" } },

          ["@function.macro"] = { fg = cp.peach, style = {} },

          ["@label"] = { fg = cp.rosewater },
          ["@namespace"] = { fg = cp.rosewater, style = {} },
          ["@module"] = { fg = cp.rosewater, style = {} },
          ["@parameter"] = { fg = cp.rosewater },
          ["@property"] = { fg = cp.rosewater },
          ["@field"] = { fg = cp.rosewater },
          ["@variable.member"] = { fg = cp.rosewater },
          ["@variable.parameter"] = { fg = cp.rosewater },

          ["@punctuation"] = { fg = cp.teal },
          ["@punctuation.delimiter"] = { fg = cp.teal },

          ["@type.builtin"] = { fg = cp.yellow },
          ["@constant.builtin"] = { fg = cp.lavender, style = {} },
          ["@constant.macro"] = { fg = cp.peach },
          ["@constructor"] = { fg = cp.sapphire },

          ["@tag"] = { fg = cp.mauve },
          ["@tag.delimiter"] = { fg = cp.sky },
          ["@tag.attribute"] = { fg = cp.teal, style = { "italic" } },

          ["@include"] = { fg = cp.teal, style = { "italic" } },
          ["@exception"] = { fg = cp.peach, style = { "italic" } },
          ["@storageclass"] = { fg = cp.maroon, style = { "italic" } },
          ["@storageclass.lifetime"] = { fg = cp.maroon, style = { "italic" } },

          ["@string.regex"] = { fg = cp.peach, style = {} },

          -- render-markdown must stay transparent too. catppuccin's
          -- render_markdown integration paints opaque surfaces
          -- (RenderMarkdownCode -> mantle, RenderMarkdownCodeInline ->
          -- surface0, RenderMarkdownH*Bg -> darkened heading colours).
          -- transparent.lua clears those at runtime, but any extra
          -- catppuccin application (for example when LazyVim re-runs the
          -- colourscheme function without firing ColorScheme) would bring
          -- them back. Re-assert transparency in the colourscheme itself so
          -- it can never regress.
          RenderMarkdownCode = { bg = cp.none },
          RenderMarkdownCodeInline = { bg = cp.none },
          RenderMarkdownCodeBorder = { bg = cp.none },
          RenderMarkdownCodeInfo = { bg = cp.none },
          RenderMarkdownCodeFallback = { bg = cp.none },
          RenderMarkdownH1Bg = { bg = cp.none },
          RenderMarkdownH2Bg = { bg = cp.none },
          RenderMarkdownH3Bg = { bg = cp.none },
          RenderMarkdownH4Bg = { bg = cp.none },
          RenderMarkdownH5Bg = { bg = cp.none },
          RenderMarkdownH6Bg = { bg = cp.none },
        }
      end
      opts.highlight_overrides = { latte = windvim_highlights, mocha = windvim_highlights }
      return opts
    end,
  },
}
