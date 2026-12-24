local schema = require("windvim.settings.schema")
local uv = vim.uv
local M = { path = vim.fn.stdpath("state") .. "/settings.json", startup = vim.o.background }

local function read()
  local raw = vim.empty_dict()
  local status
  if uv.fs_stat(M.path) then
    local ok, doc = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(M.path), "\n"))
    end)
    if not ok or type(doc) ~= "table" then
      status = "corrupt"
    elseif type(doc.version) == "number" and doc.version > 1 then
      status = "newer"
    elseif doc.version ~= 1 or type(doc.overrides) ~= "table" or vim.islist(doc.overrides) then
      status = "corrupt"
    else
      raw = doc.overrides
    end
  end
  local values, invalid = {}, {}
  for key, field in pairs(schema.by_key) do
    if key ~= "locale" then
      values[key] = field.default
      if raw[key] ~= nil then
        if schema.option(field, raw[key]) then
          values[key] = raw[key]
        else
          table.insert(invalid, key)
        end
      end
    end
  end
  return values, status, raw, invalid
end

local values, status, _, invalid = read()
M.status = status
if status or #invalid > 0 then
  vim.schedule(function()
    vim.notify(
      "WindVim 设置 / Settings · " .. (status or table.concat(invalid, ", ")) .. " · " .. M.path,
      vim.log.levels.WARN
    )
  end)
end

function M.get(key)
  return values[key]
end
function M.snapshot()
  return vim.deepcopy(values)
end

function M.animation()
  return values["appearance.animation"] and vim.env.WINDVIM_ANIMATION ~= "0" and vim.env.NO_COLOR == nil
end

-- Merge disjoint edits under a short exclusive lock. Keep fields owned by newer clients.
function M.save(before, draft, force)
  local dir = vim.fn.fnamemodify(M.path, ":h")
  vim.fn.mkdir(dir, "p")
  local lock = M.path .. ".lock"
  local fd, err = uv.fs_open(lock, "wx", 384)
  assert(fd, err)
  local tmp = M.path .. ".tmp-" .. vim.fn.getpid()
  local ok, result, details = pcall(function()
    local disk, problem, raw = read()
    if problem == "newer" then
      return "newer"
    end
    if problem == "corrupt" then
      if force ~= "backup" then
        return "corrupt"
      end
      assert(uv.fs_copyfile(M.path, M.path .. ".bak-" .. vim.uv.hrtime(), { excl = true }))
    end
    for key, field in pairs(schema.by_key) do
      if key ~= "locale" and draft[key] ~= before[key] then
        assert(schema.option(field, draft[key]), key)
        if disk[key] ~= before[key] and disk[key] ~= draft[key] and force ~= "overwrite" then
          return "conflict", key
        end
        disk[key] = draft[key]
      end
    end
    for key, value in pairs(disk) do
      if value == schema.by_key[key].default then
        raw[key] = nil
      else
        raw[key] = value
      end
    end
    if not next(raw) then
      raw = vim.empty_dict()
    end
    local data = vim.json.encode({ version = 1, overrides = raw })
    assert(vim.fn.writefile({ data }, tmp, "s") == 0)
    assert(vim.fn.readfile(tmp)[1] == data)
    assert(uv.fs_rename(tmp, M.path))
    values = disk
    M.status = nil
    return "saved"
  end)
  uv.fs_unlink(tmp)
  uv.fs_close(fd)
  uv.fs_unlink(lock)
  if not ok then
    error(result)
  end
  return result, details
end

function M.reload()
  local disk, problem = read()
  if not problem then
    values = disk
  end
  M.status = problem
end
return M
