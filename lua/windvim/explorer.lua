local M = {}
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
function M.format(item, picker)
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

function M.setup()
  -- nvim-tree's default "name" sorter compares with :lower() (case-
  -- insensitive). Snacks' explorer tree walk sorts case-sensitively, so
  -- patch its walk to ignore case and match the nvim setup exactly:
  -- folders first, then files in case-insensitive alphabetical order.
  local Tree = require("snacks.explorer.tree")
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
end
return M
