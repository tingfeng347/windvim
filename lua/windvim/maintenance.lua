local M = {}
local config = require("lazy.core.config")
local state = require("windvim.install_state")
local history = vim.fn.stdpath("state") .. "/snapshots"

local function execute(async, dir, ...)
  local args = { "git", "-c", "core.quotePath=false", "-C", dir }
  vim.list_extend(args, { ... })
  local env = vim.fn.environ()
  for key in pairs(env) do
    if key:match("^GIT_") then
      env[key] = nil
    end
  end
  env.GIT_TERMINAL_PROMPT = "0"
  local opts = { text = true, clear_env = true, env = env, timeout = 10000 }
  local result
  if async then
    local worker = coroutine.running()
    vim.system(args, opts, vim.schedule_wrap(function(output)
      local ok, message = coroutine.resume(worker, output)
      if not ok then
        vim.notify(tostring(message), vim.log.levels.ERROR)
      end
    end))
    result = coroutine.yield()
  else
    result = vim.system(args, opts):wait(10000)
  end
  assert(result.code == 0, vim.trim(result.stderr or "") ~= "" and vim.trim(result.stderr) or "Git timeout")
  return (result.stdout:gsub("\n$", ""))
end

local function git(dir, ...)
  return execute(false, dir, ...)
end

local function inspect(plugin, async)
  local dir = plugin.dir
  -- Never run stash in a parent repository, a local development clone or a linked worktree.
  assert(dir == config.options.root .. "/" .. plugin.name and not plugin.name:find("[/\\]"), "Invalid plugin path")
  for _, path in ipairs({ dir, dir .. "/.git" }) do
    assert((vim.uv.fs_lstat(path) or {}).type == "directory", "Missing or linked repository")
  end
  assert(require("lazy.manage.git").get_origin(dir) == plugin.url, "Origin mismatch")
  local head = execute(async, dir, "rev-parse", "--verify", "HEAD")
  local changes = {}
  for line in execute(async, dir, "status", "--porcelain=v1", "--untracked-files=all"):gmatch("[^\n]+") do
    if line ~= "?? doc/tags" then
      table.insert(changes, line)
    end
  end
  return { name = plugin.name, head = head, changes = changes }
end

function M.scan(done)
  local report = { total = 0, dirty = {}, errors = {}, versions = {} }
  local names = vim.tbl_keys(config.plugins)
  local remaining = done and math.min(4, math.max(1, #names)) or 1
  local function check(name)
    local plugin = config.plugins[name]
    report.total = report.total + 1
    if not plugin then
      table.insert(report.errors, name .. " · Plugin list changed")
    elseif not plugin._.is_local and plugin.url then
      local ok, item = pcall(inspect, plugin, done ~= nil)
      if not ok then
        table.insert(report.errors, name .. " · " .. tostring(item):gsub("^.-:%d+: ", ""))
      else
        report.versions[name] = item.head
        if #item.changes > 0 then
          table.insert(report.dirty, item)
        end
      end
    end
  end
  local function worker()
    while #names > 0 do
      check(table.remove(names))
    end
    remaining = remaining - 1
    if remaining == 0 then
      table.sort(report.dirty, function(first, second)
        return first.name < second.name
      end)
      table.sort(report.errors)
      if done then
        done(report)
      end
    end
  end
  if not done then
    worker()
    return report
  end
  for index = 1, remaining do
    vim.schedule(coroutine.wrap(worker))
  end
end

function M.repair(item)
  local plugin = assert(config.plugins[item.name])
  assert(not plugin._.is_local and plugin.url and not plugin._.working, item.name)
  local current = inspect(plugin)
  assert(#current.changes > 0 and vim.deep_equal(current, item), "Changes differ. Refresh first.")
  local dir = plugin.dir
  git(
    dir,
    "-c",
    "user.name=WindVim",
    "-c",
    "user.email=windvim@localhost",
    "stash",
    "push",
    "--include-untracked",
    "-m",
    "WindVim " .. os.date("%Y-%m-%d %H:%M:%S")
  )
  local id = git(dir, "rev-parse", "refs/stash")
  assert(#inspect(plugin).changes == 0, "Unresolved changes · " .. item.name .. " · " .. id)
  return id
end

function M.snapshots()
  local files = vim.fn.globpath(history, "*.json", false, true)
  table.sort(files, function(a, b)
    return a > b
  end)
  return files
end

function M.update(path, report)
  report = report or M.scan()
  assert(#report.errors == 0 and #report.dirty == 0, "Check plugin changes first")
  local target = path and assert(state.read(path), "Invalid snapshot")
  local lock = require("lazy.manage.lock")
  lock.load()
  local restore = vim.deepcopy(lock.lock)
  for name, commit in pairs(report.versions) do
    assert(not config.plugins[name]._.working, name .. " is busy")
    if target then
      local rev = target[name]
      assert(type(rev) == "string" and #rev == #commit and rev:match("^%x+$"), "Invalid snapshot · " .. name)
      restore[name] = { commit = rev, branch = (restore[name] or {}).branch or config.plugins[name].branch }
    end
  end
  local file = history .. "/" .. os.date("%Y%m%d-%H%M%S") .. "-" .. vim.uv.hrtime() .. ".json"
  state.write(file, report.versions)
  assert(vim.deep_equal(state.read(file), report.versions), "Snapshot failed")
  local manage = require("lazy.manage")
  if not target then
    return manage.update()
  end
  -- lazy.nvim caches its lockfile. Supply the snapshot in memory; its completion
  -- handler writes the actual checked-out commits, even after partial failure.
  local original = lock.lock
  lock.lock = restore
  local ok, runner = pcall(manage.restore)
  if not ok then
    lock.lock = original
    error(runner)
  end
  return runner
end

return M
