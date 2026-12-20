local M = {}

local inputs = {
  ['Add a new file or directory (directories end with a "/")'] = "新建文件或目录（目录以 / 结尾）",
  ["Copy to"] = "复制到",
  ["New File Name"] = "新文件名",
  ["New Name"] = "新名称",
  ["New Branch Name"] = "新分支名称",
  ["Enter time threshold in ms"] = "输入耗时阈值（毫秒）",
}

local selections = {
  ["Select a session"] = "选择会话",
  ["Code actions"] = "代码操作",
  ["Select remote to browse"] = "选择要浏览的远程仓库",
  ["Select language"] = "选择编程语言",
  ["Select CLI tool"] = "选择命令行工具",
  ["Select a prompt"] = "选择提示词",
  ["Select Copilot completion model"] = "选择 Copilot 补全模型",
  ["Select Trouble Mode"] = "选择 Trouble 模式",
}

local function files(subject)
  local count = subject:match("^(%d+) files$")
  return count and " " .. count .. " 个文件" or "「" .. subject .. "」"
end

local function question(prompt)
  local branch = prompt:match('^Delete branch "(.+)"%?$')
  if branch then
    return "确认删除分支「" .. branch .. "」？"
  end
  local remove = prompt:match("^Delete (.+)%?$")
  if remove then
    return "确认删除" .. files(remove) .. "？"
  end
  local from, to = prompt:match("^Move (.+) to (.+)%?$")
  if from then
    return "确认将" .. files(from) .. "移动到「" .. to .. "」？"
  end
  local path = prompt:match("^Discard changes to `(.+)`%?$")
  local count = prompt:match("^Discard changes to (%d+ files)%?$")
  if path or count then
    return "确认放弃对" .. (path and "「" .. path .. "」" or files(count)) .. "的修改？"
  end
end

local save = {
  ["[Y]es, (N)o, (C)ancel"] = "[Y]保存, (N)不保存, (C)取消",
  ["[Y]es, (N)o, Save (A)ll, (D)iscard All, (C)ancel"] = "[Y]保存, (N)不保存, (A)全部保存, (D)全部放弃, (C)取消",
}
local empty = "Replace matches with empty string?"

local function confirm(text)
  local path, choices = text:match('^%s*Save changes to "(.*)"%?%s+([^\n]+):%s*$')
  if save[choices] then
    local name = path == "" and "未命名缓冲区" or "「" .. path .. "」"
    return "是否保存对" .. name .. "的更改？\n" .. save[choices] .. ":"
  end
  if vim.trim(text) == empty .. " [y]es, (c)ancel:" then
    return "确认将匹配内容替换为空字符串？\n[y]确认, (c)取消:"
  end
end

function M.setup(hooks, i18n)
  local function enabled()
    return i18n.get_locale() == "zh_CN"
  end

  -- Translate only the rendered title, never the default or entered text.
  hooks.watch("snacks.win", function(win)
    hooks.wrap(win, "resolve", function(original)
      return function(style, ...)
        local opts = original(style, ...)
        if style == "input" and enabled() and type(opts.title) == "table" then
          for _, chunk in ipairs(opts.title) do
            if chunk[2] == "SnacksInputTitle" then
              local title = inputs[vim.trim(chunk[1])]
              if title then
                chunk[1] = " " .. title
              end
            end
          end
        end
        return opts
      end
    end)
  end)

  hooks.watch("snacks.picker.select", function(select)
    hooks.wrap(select, "select", function(original)
      return function(items, opts, callback)
        if enabled() and opts and type(opts.prompt) == "string" then
          local title = selections[opts.prompt:gsub("^%s*", ""):gsub("[%s:]*$", "")]
          if title then
            opts = vim.tbl_extend("force", {}, opts, { prompt = title })
          elseif not opts.format_item and vim.deep_equal(items, { "No", "Yes" }) then
            local label = question(opts.prompt)
            if label then
              -- Preserve the actual values and indices passed to on_choice.
              opts = vim.tbl_extend("force", {}, opts, {
                prompt = label,
                format_item = function(item)
                  return item == "Yes" and "是" or "否"
                end,
              })
            end
          end
        end
        return original(items, opts, callback)
      end
    end)
  end)

  -- Noice can suppress a repeated question after cmdline consumed it.
  hooks.watch("noice.ui.msg", function(msg)
    hooks.wrap(msg, "on_confirm", function(original)
      return function(event, kind, content)
        if kind == "confirm" and enabled() then
          local text = vim.tbl_get(content, 1, 2) or ""
          if
            (text:match('^%s*Save changes to "') or vim.trim(text) == empty)
            and not require("noice.ui.cmdline").confirm_message
          then
            require("noice.ui.state").clear(event)
          end
        end
        return original(event, kind, content)
      end
    end)
  end)

  hooks.watch("noice.text.format", function(formatter)
    hooks.wrap(formatter, "format", function(original)
      return function(message, format, opts)
        if message.kind == "confirm" and enabled() then
          local text = confirm(message:content())
          if text then
            -- Only the final line is parsed as comma-separated choices.
            local block = require("noice.text.block")(text)
            message = setmetatable({ _lines = block._lines, title = " 确认 " }, { __index = message })
          end
        end
        return original(message, format, opts)
      end
    end)
  end)

  hooks.watch("noice.ui.cmdline", function(cmdline)
    hooks.wrap(cmdline, "on_show", function(original)
      return function(event, content, pos, firstc, prompt, ...)
        if enabled() and firstc == "" and type(prompt) == "string" then
          local replacement =
            prompt:match("^replace with (.*)%? %(y%)es/%(n%)o/%(a%)ll/%(q%)uit/%(l%)ast/scroll up%(%^E%)/down%(%^Y%)$")
          if replacement then
            prompt = "替换为「"
              .. replacement
              .. "」？(y)是/(n)否/(a)全部/(q)退出/(l)替换后退出/上滚(^E)/下滚(^Y)"
          end
        end
        return original(event, content, pos, firstc, prompt, ...)
      end
    end)
  end)
end

return M
