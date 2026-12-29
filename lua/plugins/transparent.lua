local palette = require("windvim.palette")
require("windvim.kitty").setup()

-- Follow the active theme unless the user explicitly overrides transparency.
local transparent_groups = {
  "Normal",
  "NormalNC",
  "NormalSB",
  "CursorLine",
  "SignColumn",
  "SignColumnSB",
  "EndOfBuffer",
  "MsgArea",
  "Folded",
  "FoldColumn",
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "StatusLine",
  "StatusLineNC",
  -- The dashboard uses this otherwise-empty lualine component. Explicitly
  -- clearing its background prevents StatusLine from filling the whole row.
  "lualine_transparent",
  -- Ty's inferred type and parameter hints are virtual text. Keep the hint
  -- text, but do not render its rectangular background.
  "LspInlayHint",
  "TabLine",
  "TabLineFill",
  "TabLineSel",
  "WinBar",
  "WinBarNC",
  "NeoTreeNormal",
  "NeoTreeNormalNC",
  "TelescopeNormal",
  "TelescopeBorder",
  "TelescopePromptNormal",
  "TelescopePromptBorder",
  "TelescopeResultsNormal",
  "TelescopePreviewNormal",
  -- which-key maps its popup's Normal group to WhichKeyNormal.
  "WhichKeyNormal",
  "WhichKeyFloat",
  "TroubleNormal",
  "TroubleNormalNC",
  "MasonNormal",
  "LazyNormal",
  "NoicePopup",
  "NoiceCmdlinePopup",
  -- Snacks uses level-specific Normal groups for its status notifications.
  "SnacksNotifierError",
  "SnacksNotifierWarn",
  "SnacksNotifierInfo",
  "SnacksNotifierDebug",
  "SnacksNotifierTrace",
  "SnacksNotifierMinimal",
  "SnacksNotifierHistory",
  -- Keep diagnostic text visible, but do not render an opaque background
  -- behind virtual-text messages at the right edge of the editor.
  "DiagnosticVirtualTextError",
  "DiagnosticVirtualTextWarn",
  "DiagnosticVirtualTextInfo",
  "DiagnosticVirtualTextHint",
  "DiagnosticVirtualTextOk",
  -- RenderMarkdown groups are handled separately after the theme loads.
  -- Treesitter can apply these Markdown groups directly, independently of
  -- render-markdown's RenderMarkdown* extmarks.
  "@markup.heading.1.markdown",
  "@markup.heading.2.markdown",
  "@markup.heading.3.markdown",
  "@markup.heading.4.markdown",
  "@markup.heading.5.markdown",
  "@markup.heading.6.markdown",
  "@markup.raw.markdown_inline",
  "@markup.raw.block.markdown",
  "markdownH1",
  "markdownH2",
  "markdownH3",
  "markdownH4",
  "markdownH5",
  "markdownH6",
  "markdownCode",
  "markdownCodeBlock",
  -- Snacks Explorer is rendered by the Snacks picker rather than Neo-tree.
  -- These groups are created when the picker opens, so they need explicit
  -- coverage in addition to NormalFloat.
  "SnacksPicker",
  "SnacksPickerInput",
  "SnacksPickerList",
  "SnacksPickerPreview",
  "SnacksPickerBox",
  -- Each picker window remaps Border, Title, and Footer to a
  -- surface-specific group.
  "SnacksPickerBorder",
  "SnacksPickerInputBorder",
  "SnacksPickerListBorder",
  "SnacksPickerPreviewBorder",
  "SnacksPickerBoxBorder",
  "SnacksPickerTitle",
  "SnacksPickerInputTitle",
  "SnacksPickerListTitle",
  "SnacksPickerPreviewTitle",
  "SnacksPickerBoxTitle",
  "SnacksPickerFooter",
  "SnacksPickerInputFooter",
  "SnacksPickerListFooter",
  "SnacksPickerPreviewFooter",
  "SnacksPickerBoxFooter",
}

-- Picker cursor lines need a quiet surface: with a transparent terminal the
-- active candidate is otherwise impossible to distinguish from its neighbours.
local selection_groups = {
  "SnacksPickerInputCursorLine",
  "SnacksPickerPreviewCursorLine",
  "SnacksPickerBoxCursorLine",
}

local picker_border_groups = {
  "SnacksPickerBorder",
  "SnacksPickerInputBorder",
  "SnacksPickerListBorder",
  "SnacksPickerPreviewBorder",
  "SnacksPickerBoxBorder",
}

-- Use one neutral, light-grey frame for every floating UI surface.  This keeps
-- the transparent content while avoiding the previous mixed blue/orange
-- borders from individual plugins.
local float_border_groups = {
  "FloatBorder",
  "PmenuBorder",
  "TelescopeBorder",
  "TelescopePromptBorder",
  "TelescopeResultsBorder",
  "TelescopePreviewBorder",
  "WhichKeyBorder",
  "MasonHeader",
  "LazyBorder",
  "NoicePopupBorder",
  "SnacksLazyGitBorder",
}

-- Keep completion text readable without painting a solid rectangle over the
-- terminal background. The foregrounds are repeated because defining any
-- attribute on a group replaces its link. These surfaces stay independent of
-- the opaque native right-click menu configured below.
local function set_completion_popup_highlights()
  if not palette.managed() then
    return
  end
  local c = palette.get()
  local groups = {
    BlinkCmpMenu = { fg = c.muted, bg = c.bg },
    BlinkCmpMenuBorder = { fg = c.border, bg = c.bg },
    BlinkCmpMenuSelection = { bg = c.selected, bold = true },
    BlinkCmpLabelMatch = { fg = c.text, bold = true },
    BlinkCmpLabelDetail = { fg = c.muted },
    BlinkCmpLabelDescription = { fg = c.muted },
    BlinkCmpSource = { fg = c.muted },
    BlinkCmpScrollBarGutter = { bg = c.bg },
    BlinkCmpScrollBarThumb = { bg = c.thumb },
    BlinkCmpDoc = { fg = c.text, bg = c.bg },
    BlinkCmpDocBorder = { fg = c.border, bg = c.bg },
    BlinkCmpDocSeparator = { fg = c.thumb },
    BlinkCmpSignatureHelp = { fg = c.text, bg = c.bg },
    BlinkCmpSignatureHelpBorder = { fg = c.border, bg = c.bg },
    NoicePopupmenu = { fg = c.muted, bg = c.bg },
    NoiceCmdlinePopup = { fg = c.text, bg = c.bg },
  }
  if c.light then
    groups.BlinkCmpLabel = { fg = c.text }
    groups.BlinkCmpLabelDeprecated = { fg = c.muted, strikethrough = true }
  end
  for group, highlight in pairs(groups) do
    vim.api.nvim_set_hl(0, group, highlight)
  end
end

-- Snacks links untracked files (including their filenames) to NonText by
-- default. NonText is intentionally very dim in this colorscheme, which makes
-- new files and their trailing "?" status hard to read on a transparent pane.
local readable_groups = {
  SnacksPickerGitStatusUntracked = "DiagnosticInfo",
  -- Explorer's right-aligned item count (for example, "4/4") should match
  -- regular file text instead of the colorscheme's dim picker metadata.
  SnacksPickerTotals = "Normal",
  SnacksPickerPathHidden = "SnacksPickerFile",
  SnacksPickerPathIgnored = "SnacksPickerFile",
}

-- The colorscheme deliberately dims relative line numbers too far for a
-- transparent, image-backed terminal. Increase only their foreground contrast.
local line_number_groups = {
  "LineNr",
  "LineNrAbove",
  "LineNrBelow",
}

local function set_flash_label_highlight()
  if not palette.managed() then
    return
  end
  local c = palette.get()
  -- Flash's labels are shown after pressing `s`. Use red rather than the
  -- colorscheme's green label colour, while retaining their contrast surface.
  vim.api.nvim_set_hl(0, "FlashLabel", { fg = c.headings[1], bg = c.base, bold = true })
end

local function clear_lualine_backgrounds()
  local c = palette.get()
  if not c.transparent then
    return
  end
  local function clear_statusline_group(group)
    -- The mode and clock use inverse colours on a solid strip. Give only
    -- those labels the fixed WindVim status colour when clearing the strip.
    local label = group:match("^lualine_[az]_")
    local colors = label and (" guifg=" .. c.status .. " ctermfg=" .. (c.light and 238 or 153)) or ""
    vim.cmd("highlight " .. group .. " guibg=NONE ctermbg=NONE" .. colors)
  end

  -- Lualine creates extra diagnostic, Diff and transition groups at runtime;
  -- clearing only its six base sections leaves opaque islands behind.
  for _, group in ipairs(vim.fn.getcompletion("lualine_", "highlight")) do
    clear_statusline_group(group)
  end
  clear_statusline_group("StatusLine")
  clear_statusline_group("StatusLineNC")
end

-- Use the real nvim-web-devicons for Explorer formatting; LazyVim's other
-- MiniIcons-based surfaces stay untouched. LazyVim installs mini.icons and
-- registers package.preload["nvim-web-devicons"] as a mock, so require() would
-- hand back the mock even with the real plugin installed. Load LazyVim's own
-- copy of the plugin directly (loadfile) to bypass the mock. When it is not
-- installed (or fails to load), return nil so callers keep Snacks' default
-- icons instead of erroring.
local nvim_devicons
local function get_nvim_devicons()
  if nvim_devicons then
    return nvim_devicons
  end
  local root = vim.fn.stdpath("data") .. "/lazy/nvim-web-devicons"
  local loader = loadfile(root .. "/lua/nvim-web-devicons.lua")
  if not loader then
    return nil
  end
  vim.opt.rtp:append(root)
  local ok, devicons = pcall(loader)
  if not ok or not devicons then
    return nil
  end
  devicons.setup()
  nvim_devicons = devicons
  return nvim_devicons
end

-- Match the local nvim-tree presentation without changing Snacks Explorer's
-- behavior: use the same chevrons and folder glyphs, and replace Snacks'
-- connector drawing (│├└) with indentation only.
local function nvim_tree_format(item, picker)
  local ret = Snacks.picker.format.file(item, picker)
  for _, part in ipairs(ret) do
    if part.virtual and part[1] ~= " " then
      if item.dir then
        part[1] = item.open and " " or " "
        part[2] = "SnacksPickerDirectory"
      else
        local name = vim.fn.fnamemodify(item.file, ":t")
        local devicons = get_nvim_devicons()
        if devicons then
          local icon, hl = devicons.get_icon(name, nil, { default = true })
          part[1] = icon .. " "
          part[2] = hl
        end
      end
      break
    end
  end
  if not item.parent then
    return ret
  end

  local depth = 0
  local parent = item.parent
  while parent and parent.parent do
    depth = depth + 1
    parent = parent.parent
  end

  local prefix = string.rep("  ", depth)
  if item.dir then
    prefix = prefix .. (item.open and " " or " ")
  else
    prefix = prefix .. "  "
  end
  ret[1] = { prefix, "SnacksPickerTree" }
  return ret
end

local original_pumblend
local function apply_highlights()
  if not palette.managed() then
    if original_pumblend then
      vim.o.pumblend = original_pumblend
      original_pumblend = nil
    end
    return
  end
  local c = palette.get()
  if c.transparent then
    for _, group in ipairs(transparent_groups) do
      vim.cmd("highlight " .. group .. " guibg=NONE ctermbg=NONE")
    end
  else
    for _, group in ipairs({
      "Normal",
      "NormalNC",
      "NormalFloat",
      "SnacksPicker",
      "SnacksPickerList",
      "SnacksPickerInput",
      "SnacksPickerPreview",
    }) do
      vim.api.nvim_set_hl(0, group, { fg = c.text, bg = c.bg })
    end
  end
  if c.light then
    -- A different fill on a title or border paints a full cell around the
    -- rounded glyph. Use the same surface even on inactive floating windows.
    for _, group in ipairs({
      "SnacksNormal",
      "SnacksNormalNC",
      "SnacksInputNormal",
      "SnacksPickerBox",
      "MasonNormal",
      "LazyNormal",
      "WhichKeyNormal",
      "NoicePopup",
      "NoiceConfirm",
    }) do
      vim.api.nvim_set_hl(0, group, { fg = c.text, bg = c.bg })
    end
    for _, group in ipairs({ "FloatTitle", "FloatFooter", "SnacksFooter", "SnacksInputTitle", "NoiceCmdlinePopupTitle" }) do
      vim.api.nvim_set_hl(0, group, { fg = c.title, bg = c.bg })
    end
    for _, group in ipairs({
      "SnacksInputBorder",
      "NoiceCmdlinePopupBorder",
      "NoiceConfirmBorder",
      "NoicePopupmenuBorder",
    }) do
      vim.api.nvim_set_hl(0, group, { fg = c.border, bg = c.bg, blend = 0 })
    end
    -- Noice links search to a diagnostic sign instead of its popup border.
    vim.api.nvim_set_hl(0, "NoiceCmdlinePopupBorderSearch", { fg = c.headings[3], bg = c.bg })
    vim.api.nvim_set_hl(0, "Comment", { fg = c.muted, italic = true })
  end
  -- Use solid borders on light surfaces, where blending can hide the outline.
  for _, group in ipairs(float_border_groups) do
    vim.api.nvim_set_hl(0, group, { fg = c.border, bg = c.bg, blend = c.light and 0 or 35 })
  end
  -- The native right-click PopUp menu overlays editor text. Unlike floating
  -- windows, pumblend also blends the underlying glyphs into the menu, so a
  -- solid background alone cannot prevent overlapping text.
  original_pumblend = original_pumblend or vim.o.pumblend
  vim.o.pumblend = 0
  vim.api.nvim_set_hl(0, "Pmenu", { fg = c.text, bg = c.base, blend = 0 })
  vim.api.nvim_set_hl(0, "PmenuBorder", { fg = c.border, bg = c.base, blend = 0 })
  vim.api.nvim_set_hl(0, "PmenuSel", { fg = c.base, bg = c.menu, bold = true })
  vim.api.nvim_set_hl(0, "PmenuKind", { fg = c.text, bg = c.base })
  vim.api.nvim_set_hl(0, "PmenuKindSel", { fg = c.base, bg = c.menu, bold = true })
  vim.api.nvim_set_hl(0, "PmenuExtra", { fg = c.muted, bg = c.base })
  vim.api.nvim_set_hl(0, "PmenuExtraSel", { fg = c.base, bg = c.menu })
  vim.api.nvim_set_hl(0, "PmenuMatch", { fg = c.text, bold = true, bg = c.base })
  vim.api.nvim_set_hl(0, "PmenuMatchSel", { fg = c.base, bold = true, bg = c.menu })
  vim.api.nvim_set_hl(0, "PmenuSbar", { bg = c.track })
  vim.api.nvim_set_hl(0, "PmenuThumb", { bg = c.thumb })
  -- Reapply completion highlights after the colorscheme links BlinkCmp groups
  -- back to the native popup groups.
  set_completion_popup_highlights()
  for _, group in ipairs(selection_groups) do
    vim.api.nvim_set_hl(0, group, { bg = c.selected, blend = c.light and 0 or 45 })
  end
  -- The preview floats over the editor, so its active line needs an opaque
  -- surface; otherwise the editor text underneath bleeds through the row.
  vim.api.nvim_set_hl(0, "SnacksPickerPreviewCursorLine", { bg = c.selected, blend = 0 })
  -- Snacks Explorer renders its file rows through this group.
  vim.api.nvim_set_hl(0, "SnacksPickerListCursorLine", { bg = c.selected, blend = c.light and 0 or 45 })
  for _, group in ipairs({
    -- The outer picker box uses SnacksTitle, unlike the preview pane.
    "SnacksTitle",
    "WhichKeyTitle",
    "SnacksPickerTitle",
    "SnacksPickerListTitle",
    "SnacksPickerPreviewTitle",
    "SnacksPickerBoxTitle",
  }) do
    vim.api.nvim_set_hl(0, group, { fg = c.title, bg = c.bg })
  end
  for _, group in ipairs(picker_border_groups) do
    vim.api.nvim_set_hl(0, group, { fg = c.border, bg = c.bg, blend = c.light and 0 or 35 })
  end
  -- Explorer keeps its hidden input slot above the file list. Hide only that
  -- slot's unused border/title so no rectangular cap appears above the
  -- sidebar separator.
  vim.api.nvim_set_hl(0, "SnacksPickerInputBorder", { fg = "NONE", bg = "NONE" })
  vim.api.nvim_set_hl(0, "SnacksPickerInputTitle", { fg = "NONE", bg = "NONE" })
  -- Match the separate nvim configuration's one-cell sidebar separator.
  -- Snacks maps its Explorer separator through SnacksWinSeparator.
  vim.api.nvim_set_hl(0, "WinSeparator", { fg = c.separator, bg = "NONE" })
  vim.api.nvim_set_hl(0, "SnacksWinSeparator", { fg = c.separator, bg = "NONE" })
  for group, target in pairs(readable_groups) do
    vim.api.nvim_set_hl(0, group, { link = target })
  end
  for group, fg in pairs({ SnacksPickerFile = c.text, SnacksPickerDirectory = c.accent, SnacksPickerDir = c.accent }) do
    vim.api.nvim_set_hl(0, group, { fg = fg, bg = "NONE" })
  end
  vim.api.nvim_set_hl(0, "SnacksPickerTree", { fg = c.thumb, bg = "NONE" })
  for _, group in ipairs(line_number_groups) do
    vim.api.nvim_set_hl(0, group, { fg = c.line, bg = "NONE" })
  end
  set_flash_label_highlight()
  -- Neovim displays the terminal window indicator ("TERMINAL") with
  -- ModeMsg. Its colorscheme default is too dim when tmux exposes only the
  -- 256-color capability. Pin a readable foreground inside tmux while
  -- keeping the transparent background and the normal terminal untouched.
  if vim.env.TMUX and vim.env.TMUX ~= "" then
    vim.api.nvim_set_hl(0, "ModeMsg", { fg = c.status, bg = "NONE", ctermfg = 153, ctermbg = "NONE" })
  end
  clear_lualine_backgrounds()
  -- Match nvim's visual-selection treatment: muted slate rather than the
  -- colorscheme's brighter blue, with the selected text kept bold.
  vim.api.nvim_set_hl(0, "Visual", { bg = c.selected, bold = true })
  vim.api.nvim_set_hl(0, "VisualNOS", { bg = c.selected, bold = true })
  for level, color in ipairs(c.headings) do
    -- Keep six-level title text and source syntax colours without rendering a
    -- coloured title strip.
    vim.api.nvim_set_hl(0, "RenderMarkdownH" .. level, { fg = color })
    vim.api.nvim_set_hl(0, "RenderMarkdownH" .. level .. "Bg", { bg = "NONE" })
    vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", { fg = color, bg = "NONE" })
    vim.api.nvim_set_hl(0, "markdownH" .. level, { fg = color, bg = "NONE" })
  end
  vim.api.nvim_set_hl(0, "RenderMarkdownCode", { bg = "NONE" })
  vim.api.nvim_set_hl(0, "RenderMarkdownCodeInline", { bg = "NONE" })
  vim.api.nvim_set_hl(0, "RenderMarkdownIndent", { fg = c.separator, bg = "NONE" })
end

local transparent_group = vim.api.nvim_create_augroup("lazyvim_transparent_background", { clear = true })

-- Neovim reads the ANSI palette once at TermOpen. Keep overrides buffer-local
-- so opening a light terminal never changes later dark sessions.
vim.api.nvim_create_autocmd("TermOpen", {
  group = transparent_group,
  callback = function(event)
    if not palette.managed() or not palette.get().light then
      return
    end
    local a = palette.latte_accents
    local colors = { a.red, a.green, a.yellow, a.blue, a.mauve, a.teal }
    for i, color in ipairs(colors) do
      vim.b[event.buf]["terminal_color_" .. i] = color
      vim.b[event.buf]["terminal_color_" .. (i + 8)] = color
    end
  end,
})

vim.api.nvim_create_autocmd("ColorScheme", {
  group = transparent_group,
  callback = function()
    palette.capture()
    apply_highlights()
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  group = transparent_group,
  callback = apply_highlights,
})

vim.api.nvim_create_autocmd("User", {
  group = transparent_group,
  pattern = "VeryLazy",
  callback = function()
    apply_highlights()
    -- Lualine is also loaded by VeryLazy and can define its segment groups
    -- after this event callback. Reapply once those groups exist.
    vim.defer_fn(apply_highlights, 50)
  end,
})

-- A picker opens several windows in one event loop turn. Refresh once after
-- their highlights, LSP inlay hints and Markdown groups have been defined.
local pending_refresh = false
local function schedule_refresh()
  if pending_refresh then
    return
  end
  pending_refresh = true
  vim.schedule(function()
    pending_refresh = false
    apply_highlights()
  end)
end

vim.api.nvim_create_autocmd({ "WinNew", "LspAttach" }, {
  group = transparent_group,
  callback = schedule_refresh,
})

-- blink.cmp creates its menu window on demand and catppuccin re-links its
-- groups to the native popup groups whenever the colorscheme is reloaded.
-- Reapply the transparent completion surfaces each time the menu opens.
vim.api.nvim_create_autocmd("User", {
  group = transparent_group,
  pattern = "BlinkCmpMenuOpen",
  callback = set_completion_popup_highlights,
})

-- Lualine creates mode and transition groups during rendering. One delayed
-- scan covers a burst of related window, buffer and mode changes.
local pending_statusline = false
vim.api.nvim_create_autocmd({ "ColorScheme", "ModeChanged", "BufEnter", "WinEnter", "VimResized" }, {
  group = transparent_group,
  callback = function()
    if pending_statusline then
      return
    end
    pending_statusline = true
    vim.defer_fn(function()
      pending_statusline = false
      clear_lualine_backgrounds()
    end, 100)
  end,
})

-- render-markdown is loaded for Markdown buffers and creates its highlight
-- groups after startup. Apply again once that filetype finishes loading.
vim.api.nvim_create_autocmd("FileType", {
  group = transparent_group,
  pattern = "markdown",
  callback = schedule_refresh,
})

vim.api.nvim_create_autocmd("BufEnter", {
  group = transparent_group,
  callback = function(args)
    if vim.bo[args.buf].filetype == "markdown" then
      -- render-markdown attaches asynchronously after the buffer is entered.
      vim.defer_fn(apply_highlights, 50)
    end
  end,
})

-- Apply once in case this file is sourced after the colorscheme has loaded.
apply_highlights()

return {
  {
    "mason-org/mason.nvim",
    opts = { ui = { backdrop = 100, border = "rounded" } },
  },
  {
    "nvim-tree/nvim-web-devicons",
    lazy = true,
    opts = {},
  },
  {
    "folke/flash.nvim",
    opts = function(_, opts)
      -- Flash creates its default highlights when the plugin loads, after the
      -- global colorscheme hooks above. Reapply this one scoped override then.
      vim.schedule(set_flash_label_highlight)
      return opts
    end,
  },
  {
    "folke/snacks.nvim",
    init = function()
      -- nvim-tree's default "name" sorter compares with :lower() (case-
      -- insensitive). Snacks' explorer tree walk sorts case-sensitively, so
      -- patch its walk to ignore case and match the nvim setup exactly:
      -- folders first, then files in case-insensitive alphabetical order.
      local Tree = require("snacks.explorer.tree")
      local orig_walk = Tree.walk
      function Tree:walk(node, fn, opts)
        local abort = fn(node)
        if abort ~= nil then
          return abort
        end
        local children = vim.tbl_values(node.children)
        table.sort(children, function(a, b)
          if a.dir ~= b.dir then
            return a.dir
          end
          return a.name:lower() < b.name:lower()
        end)
        for c, child in ipairs(children) do
          child.last = c == #children
          abort = false
          if child.dir and (child.open or (opts and opts.all)) then
            abort = self:walk(child, fn, opts)
          else
            abort = fn(child)
          end
          if abort then
            return true
          end
        end
        return false
      end
    end,
    opts = {
      picker = {
        -- Keep the area outside rounded picker borders at the editor brightness.
        layouts = { default = { layout = { backdrop = false } } },
        icons = {
          files = {
            dir = " ",
            dir_open = " ",
          },
        },
        sources = {
          explorer = {
            format = nvim_tree_format,
            layout = {
              preset = "sidebar",
              preview = false,
              hidden = { "input" },
              layout = {
                width = 30,
                min_width = 30,
              },
            },
          },
        },
        formatters = {
          file = {
            -- Keep Git decorations, but do not use them as the filename's
            -- highlight. This makes the Explorer text match Normal.
            git_status_hl = false,
          },
        },
      },
      notifier = {
        -- The compact renderer still draws a boxed notification surface in
        -- this UI. Minimal removes that surface entirely.
        style = "minimal",
      },
      styles = {
        -- A dimmed backdrop exposes the rectangular grid outside rounded
        -- borders. Explicit styles (e.g. Zen) can still opt into dimming.
        float = { backdrop = false },
        -- Dashboard keeps its own window highlight mapping. Map its empty
        -- statusline row to Normal so the homepage does not inherit the
        -- opaque global StatusLine background.
        dashboard = {
          wo = {
            winhighlight = "Normal:SnacksDashboardNormal,NormalFloat:SnacksDashboardNormal,StatusLine:Normal,StatusLineNC:Normal",
          },
        },
        notification = {
          -- Keep minimal notifications over the underlying editor surface.
          wo = { winblend = 100 },
        },
        lazygit = {
          -- Frame only the outer floating terminal. LazyGit's own panes stay
          -- transparent and continue to use its generated colours.
          border = "rounded",
          backdrop = false,
          wo = {
            winhighlight = table.concat({
              "Normal:SnacksNormal",
              "NormalNC:SnacksNormalNC",
              "WinBar:SnacksWinBar",
              "WinBarNC:SnacksWinBarNC",
              "FloatTitle:SnacksTitle",
              "FloatFooter:SnacksFooter",
              "WinSeparator:SnacksWinSeparator",
              "FloatBorder:SnacksLazyGitBorder",
            }, ","),
          },
        },
      },
    },
  },
}
