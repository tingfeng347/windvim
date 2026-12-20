-- With cmdheight=0 the mini popup ends immediately above the statusline.
-- Moving and shrinking it in one NUI layout update can draw the old bottom
-- row over the statusline for one frame. Shrink in place before the move.
local function stabilize_mini()
  local mini = require("noice.view").get_view("mini", {})
  local view = mini and mini.view
  if not view or type(view.reset) ~= "function" then
    return
  end

  local reset = view.reset
  function view:reset(old, new)
    local win = self._nui and self._nui.winid
    local height = type(new.size) == "table" and new.size.height
    if
      win
      and vim.api.nvim_win_is_valid(win)
      and type(height) == "number"
      and height < vim.api.nvim_win_get_height(win)
    then
      vim.api.nvim_win_set_height(win, height)
    end
    return reset(self, old, new)
  end
end

return {
  {
    "folke/noice.nvim",
    init = function()
      -- LazyLoad runs after Noice's scheduled setup; keep LazyVim's config.
      vim.api.nvim_create_autocmd("User", {
        pattern = "LazyLoad",
        callback = function(event)
          if event.data == "noice.nvim" then
            stabilize_mini()
            return true
          end
        end,
      })
    end,
  },
}
