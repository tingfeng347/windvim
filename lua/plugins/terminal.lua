-- A tmux-popup style shell.
--
-- snacks picks the terminal window from whether a command was given
-- (snacks/terminal.lua):
--     position = cmd and "float" or "bottom"
-- so <C-/> / <leader>tt / <leader>tT (no command) open a bottom split
-- (see config/keymaps.lua). The panel below passes an explicit `win`, resolved
-- last and therefore wins. snacks keys terminals by (cmd, cwd, env, count), so
-- `count` is used to keep this float separate from the bottom terminal.
--
-- The right-hand Codex sidebar is not here anymore; it is served by
-- folke/sidekick.nvim (see plugins/sidekick.lua).
return {
  {
    "folke/snacks.nvim",
    keys = {
      -- A tmux-popup style terminal: a centered floating shell.
      {
        "<leader>tp",
        function()
          local size = require("windvim.settings.store").get("terminal.size") / 100
          local runtime = require("windvim.settings.runtime")
          Snacks.terminal.focus(nil, {
            cwd = runtime.terminal(false).cwd,
            shell = runtime.shell(),
            -- separate id, otherwise the float would reuse the bottom terminal
            count = 2,
            win = {
              position = "float",
              -- snacks only draws a border when this is set explicitly
              -- (`vim.o.winborder` is not picked up on its own), and the
              -- terminal float has no border by default. Keep it consistent
              -- with the other floating windows (Snacks picker, LazyGit).
              border = runtime.value("terminal.border", "rounded"),
              width = size,
              height = size,
              keys = {
                -- Keep Esc for TUIs such as Codex. Snacks' double-Esc escape
                -- forwards the first Esc, which can interrupt a running task.
                -- Hide with Ctrl+/; use Ctrl-\ Ctrl-N for terminal normal mode.
                term_normal = false,
              },
            },
          })
        end,
        desc = "Terminal (float, centered)",
      },
    },
  },
}
