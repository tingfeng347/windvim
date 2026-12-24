local M = {}
M.groups = {
  { "外观与界面", "Appearance" },
  { "编辑器", "Editor" },
  { "AI 面板", "AI panels" },
  { "终端", "Terminal" },
  { "插件维护", "Maintenance" },
}
local auto = { "auto", "跟随默认", "Default" }
local on, off = { true, "开", "On" }, { false, "关", "Off" }
local function item(group, key, zh, en, options, help, english)
  return {
    group = group,
    key = key,
    name = { zh, en },
    options = options,
    default = options[1][1],
    help = {
      help,
      english,
    },
  }
end

M.items = {
  item(
    1,
    "appearance.theme",
    "颜色主题",
    "Theme",
    {
      { "auto", "跟随启动背景", "Startup background" },
      { "light", "Latte · 浅色", "Latte · Light" },
      { "dark", "Mocha · 深色", "Mocha · Dark" },
    },
    "即时预览。保存后重启仍生效，Space u b 临时切换。",
    "Live preview. Space u b switches for this session only."
  ),
  item(
    1,
    "appearance.transparent",
    "透明背景",
    "Transparency",
    { { "auto", "跟随主题", "Theme default" }, on, off },
    "默认 Latte 仅底栏透明，Mocha 全透明。其他主题保持原样。",
    "Defaults to a transparent statusline in Latte and full transparency in Mocha."
  ),
  item(
    1,
    "appearance.animation",
    "首页动画",
    "Dashboard animation",
    { on, off },
    "返回首页后生效。小窗口或失焦时自动暂停。",
    "Applies on returning home. Pauses in small or unfocused windows."
  ),
  item(
    1,
    "locale",
    "界面语言",
    "Language",
    { { "zh_CN", "简体中文", "简体中文" }, { "en", "English", "English" } },
    "保存后切换，与 Space u H 共用语言偏好。",
    "Applied on save. Shares the preference used by Space u H."
  ),
  item(
    2,
    "editor.numbers",
    "行号模式",
    "Line numbers",
    {
      auto,
      { "absolute", "绝对", "Absolute" },
      { "relative", "相对", "Relative" },
      { "both", "混合", "Hybrid" },
      { "off", "关闭", "Off" },
    },
    "预览当前编辑窗口。保存后应用到普通文件窗口。",
    "Preview in the current file. Save for regular editing windows."
  ),
  item(
    2,
    "editor.wrap",
    "自动换行",
    "Line wrap",
    { auto, on, off },
    "只改变长行的显示方式，不修改文件。",
    "Wrap long lines on screen without editing the file."
  ),
  item(
    2,
    "editor.format",
    "保存时格式化",
    "Format on save",
    { auto, on, off },
    "保存设置后生效。单个文件的格式化开关优先。",
    "Applies on save. Explicit buffer settings take priority."
  ),
  item(
    3,
    "ai.width",
    "侧栏宽度",
    "Sidebar width",
    { { "1/3", "1/3" }, { "1/4", "25%" }, { "2/5", "40%" }, { "1/2", "50%" } },
    "下次打开首列时生效，不改变现有会话。",
    "Used for the next first column. Keeps open sessions intact."
  ),
  item(
    3,
    "ai.limit",
    "每列面板上限",
    "Panels per column",
    { { 3, "3" }, { 2, "2" }, { 1, "1" } },
    "下次打开面板时生效，不重排当前面板。",
    "Used on the next panel open. Existing panels stay in place."
  ),
  item(
    4,
    "terminal.size",
    "浮动终端尺寸",
    "Floating terminal",
    { { 85, "85%" }, { 70, "70%" }, { 95, "95%" } },
    "下次新建浮动终端时生效。现有终端保持原尺寸。",
    "Applies to new floating terminals. Existing shells keep their size."
  ),
}
M.by_key = {}
for _, field in ipairs(M.items) do
  M.by_key[field.key] = field
end
function M.option(field, value)
  if field.key == "appearance.theme" and type(value) == "string" and value:match("^scheme:") then
    local name = require("windvim.settings.themes").name(value)
    if name then
      return { value, name }
    end
  end
  for i, opt in ipairs(field.options) do
    if opt[1] == value then
      return opt, i
    end
  end
end
function M.text(pair)
  local lang = package.loaded.lazyvim_i18n
  if lang and lang.get_locale() == "en" then
    return pair[2]
  end
  return pair[1]
end
return M
