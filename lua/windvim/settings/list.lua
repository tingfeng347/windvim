local schema = require("windvim.settings.schema")
local M = {}

-- Headings occupy screen rows, but are never keyboard or mouse targets.
local function viewport(lines, selected, height, center)
  local first = math.max(1, math.min(selected - (center and math.floor(height / 2) or height - 1), #lines - height + 1))
  return vim.list_slice(lines, first, first + height - 1)
end

function M.categories(group, height)
  local lines, selected = {}, 1
  for i, cat in ipairs(schema.groups) do
    if schema.sections[i] then
      if height >= #schema.groups + 9 and i > 1 then
        table.insert(lines, {})
      end
      table.insert(lines, { title = schema.text(schema.sections[i]) })
    end
    if i == group then
      selected = #lines + 1
    end
    table.insert(lines, { index = i, name = schema.text(cat) })
  end
  return viewport(lines, selected, height, true)
end

function M.entries(rows, index, height, choices, search)
  local lines, selected = {}, 1
  local last
  for i, f in ipairs(choices or rows) do
    if not choices and not search and f.section and last ~= f.section then
      table.insert(lines, { title = schema.text(f.section) })
      last = f.section
    end
    if i == index then
      selected = #lines + 1
    end
    table.insert(lines, { index = i })
  end
  return viewport(lines, selected, height, true)
end
return M
