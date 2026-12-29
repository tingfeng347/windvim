local schema = require("windvim.settings.schema")
local uv = vim.uv
local M = {}

-- Never execute configuration, import paths or overwrite an existing export.
function M.export(path, values)
  local data = vim.json.encode({ version = 1, preferences = values }) .. "\n"
  local fd, err = uv.fs_open(path, "wx", 384)
  assert(fd, err)
  local n, msg = uv.fs_write(fd, data, 0)
  uv.fs_close(fd)
  if n ~= #data then
    uv.fs_unlink(path)
    error(msg or "incomplete export")
  end
end

function M.import(path)
  local stat = uv.fs_stat(path)
  assert(stat and stat.type == "file" and stat.size <= 1024 * 1024, "Invalid settings file")
  local doc = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  assert(type(doc) == "table" and doc.version == 1, "Unsupported settings version")
  local values = doc.preferences or doc.overrides
  assert(type(values) == "table" and not vim.islist(values), "Invalid settings")
  for key, value in pairs(values) do
    local f = schema.by_key[key]
    assert(f and schema.option(f, value), "Invalid setting: " .. key)
  end
  return values
end
return M
