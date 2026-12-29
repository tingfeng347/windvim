local M = {}
M.sections = {
  [1] = { "个性化", "Personalization" },
  [4] = { "编辑体验", "Editing" },
  [8] = { "开发工具", "Development" },
  [11] = { "工作环境", "Workspace" },
  [14] = { "系统管理", "System" },
}
M.groups = {
  { "外观与主题", "Appearance" },
  { "首页", "Dashboard" },
  { "界面组件", "Interface" },
  { "编辑器", "Editor" },
  { "缩进与格式", "Formatting" },
  { "输入与补全", "Completion" },
  { "搜索与导航", "Navigation" },
  { "代码诊断", "Diagnostics" },
  { "Git 集成", "Git" },
  { "Markdown", "Markdown" },
  { "AI 助手", "AI assistant" },
  { "终端", "Terminal" },
  { "消息与提示", "Notifications" },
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
    "使用终端背景。透明度和高斯模糊由终端或桌面控制。",
    "On uses the terminal background. Set opacity and blur in your terminal."
  ),
  item(
    2,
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
    4,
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
    4,
    "editor.wrap",
    "自动换行",
    "Line wrap",
    { auto, on, off },
    "只改变长行的显示方式，不修改文件。",
    "Wrap long lines on screen without editing the file."
  ),
  item(
    5,
    "editor.format",
    "保存时格式化",
    "Format on save",
    { auto, on, off },
    "保存设置后生效。单个文件的格式化开关优先。",
    "Applies on save. Explicit buffer settings take priority."
  ),
  item(
    11,
    "ai.width",
    "侧栏宽度",
    "Sidebar width",
    { { "1/3", "1/3" }, { "1/4", "25%" }, { "2/5", "40%" }, { "1/2", "50%" } },
    "下次打开首列时生效，不改变现有会话。",
    "Used for the next first column. Keeps open sessions intact."
  ),
  item(
    11,
    "ai.limit",
    "每列面板上限",
    "Panels per column",
    { { 3, "3" }, { 2, "2" }, { 1, "1" } },
    "下次打开面板时生效，不重排当前面板。",
    "Used on the next panel open. Existing panels stay in place."
  ),
  item(
    12,
    "terminal.size",
    "浮动终端尺寸",
    "Floating terminal",
    { { 85, "85%" }, { 70, "70%" }, { 95, "95%" } },
    "下次新建浮动终端时生效。现有终端保持原尺寸。",
    "Applies to new floating terminals. Existing shells keep their size."
  ),
}
local function range(min, max, unit)
  return { min = min, max = max, unit = unit or "" }
end
local function add(g, key, zh, en, opts, h, e, section)
  local choices = { auto }
  if opts == nil then
    choices = { auto, on, off }
  elseif not opts.min then
    for _, choice in ipairs(opts) do
      table.insert(choices, choice)
    end
  end
  local f = item(g, key, zh, en, choices, h, e)
  f.range = opts and opts.min and opts or nil
  f.section = section
  table.insert(M.items, f)
end
local border = {
  { "rounded", "圆角", "Rounded" },
  { "single", "直角", "Single" },
  { "double", "双线", "Double" },
  { "none", "无", "None" },
}
add(
  1,
  "ui.border",
  "浮窗边框",
  "Window border",
  border,
  "影响使用默认边框的浮窗。",
  "Applies to floats using the editor border."
)
add(
  1,
  "ui.cursor",
  "光标样式",
  "Cursor shape",
  { { "block", "方块", "Block" }, { "ver25", "竖线", "Bar" }, { "hor20", "下划线", "Underline" } },
  "统一各模式的光标形状，需终端支持。",
  "Use one cursor shape in all modes. Requires terminal support."
)
add(
  2,
  "home.logo",
  "显示 Logo",
  "Show logo",
  nil,
  "隐藏标志时也会暂停动画。",
  "Hiding the logo also pauses animation."
)
add(
  2,
  "home.interval",
  "动画帧间隔",
  "Frame interval",
  range(40, 500, " ms"),
  "间隔越小越快，默认 120 毫秒。",
  "Shorter intervals animate faster. Default 120 ms."
)
add(
  2,
  "home.stats",
  "启动统计",
  "Startup stats",
  nil,
  "显示已加载插件数和启动用时。",
  "Show loaded plugins and startup time."
)
add(
  2,
  "home.keys",
  "快捷入口",
  "Shortcuts",
  { { "full", "全部", "All" }, { "compact", "精简", "Compact" } },
  "精简时保留文件、新建、最近、管理中心和退出。",
  "Compact keeps files, new, recent, manager and quit."
)
add(
  3,
  "ui.tabs",
  "标签栏",
  "Buffer tabs",
  { { 2, "始终显示", "Always" }, { 1, "多个缓冲区", "Multiple buffers" }, { 0, "隐藏", "Hidden" } },
  "控制顶部文件标签栏。",
  "Show or hide the buffer tab bar."
)
add(
  3,
  "ui.status",
  "状态栏",
  "Status line",
  { { 3, "全局", "Global" }, { 2, "每个窗口", "Per window" }, { 0, "隐藏", "Hidden" } },
  "设置编辑窗口底部状态栏。",
  "Choose the status line layout."
)
add(
  3,
  "ui.crumbs",
  "面包屑导航",
  "Breadcrumbs",
  nil,
  "在文件顶部显示代码或标题路径。",
  "Show the symbol path above files."
)
add(
  3,
  "ui.indent",
  "缩进辅助线",
  "Indent guides",
  nil,
  "在代码块旁绘制缩进线。",
  "Draw vertical indentation guides."
)
add(
  3,
  "ui.scroll",
  "滚动动画",
  "Scroll animation",
  nil,
  "使用 Snacks 动画过渡滚动位置。",
  "Animate scrolling with Snacks."
)
add(
  4,
  "editor.cursorline",
  "高亮当前行",
  "Cursor line",
  nil,
  "突出光标所在行。",
  "Highlight the current line."
)
add(
  4,
  "editor.list",
  "显示空白字符",
  "Show whitespace",
  nil,
  "标出制表符和行尾空格。",
  "Mark tabs and trailing whitespace."
)
add(
  4,
  "editor.column",
  "列宽参考线",
  "Column guide",
  range(0, 300),
  "指定列号，0 隐藏参考线。",
  "Column number, zero hides the guide."
)
local scroll = { "滚动", "Scrolling" }
add(
  4,
  "editor.scrolloff",
  "垂直滚动留白",
  "Vertical context",
  range(0, 50),
  "光标上下尽量保留的行数。",
  "Lines kept above and below the cursor.",
  scroll
)
add(
  4,
  "editor.sidescrolloff",
  "水平滚动留白",
  "Horizontal context",
  range(0, 100),
  "不换行时光标左右保留的列数。",
  "Columns kept around the cursor without wrapping.",
  scroll
)
add(
  4,
  "editor.smoothscroll",
  "逐屏幕行滚动",
  "Smooth wrapped lines",
  nil,
  "允许长行的一部分滚出窗口。",
  "Scroll through a wrapped line in screen rows.",
  scroll
)
add(
  5,
  "indent.shiftwidth",
  "缩进宽度",
  "Indent width",
  range(1, 16),
  "每级缩进的空格数，项目和文件类型可覆盖。",
  "Spaces per indent. Project and filetype rules can override."
)
add(
  5,
  "indent.tabstop",
  "Tab 宽度",
  "Tab width",
  range(1, 16),
  "制表符显示占用的列数。",
  "Columns occupied by a tab."
)
add(
  5,
  "indent.expandtab",
  "空格代替 Tab",
  "Expand tabs",
  nil,
  "插入缩进时使用空格，保留原文件内容。",
  "Use spaces for new indentation."
)
add(
  5,
  "indent.autoindent",
  "自动缩进",
  "Auto indent",
  nil,
  "换行时继承上一行缩进，语言缩进规则仍可生效。",
  "Copy indentation on newline. Language rules may override."
)
add(
  6,
  "cmp.menu",
  "自动弹出补全",
  "Auto completion",
  nil,
  "关闭后仍可手动触发补全。",
  "Manual completion remains available."
)
add(
  6,
  "cmp.delay",
  "补全延迟",
  "Menu delay",
  range(0, 2000, " ms"),
  "输入后等待多久显示候选。",
  "Wait before showing suggestions."
)
add(
  6,
  "cmp.pairs",
  "输入时自动配对",
  "Auto pairs",
  nil,
  "自动配对括号和引号。",
  "Pair brackets and quotes as you type."
)
add(
  6,
  "cmp.brackets",
  "补全函数括号",
  "Function brackets",
  nil,
  "接受函数补全时补齐括号。",
  "Add brackets on function completion."
)
add(
  6,
  "cmp.tab",
  "Tab 接受补全",
  "Accept with Tab",
  nil,
  "关闭时保留片段跳转及缩进。",
  "Keep snippet navigation and indentation when disabled."
)
add(
  6,
  "cmp.docs",
  "自动显示文档",
  "Show documentation",
  nil,
  "选中候选时显示文档浮窗。",
  "Show documentation for the selected item."
)
add(
  6,
  "cmp.docdelay",
  "文档延迟",
  "Documentation delay",
  range(0, 3000, " ms"),
  "等待多久显示补全文档。",
  "Wait before opening documentation."
)
add(
  7,
  "search.ignorecase",
  "忽略大小写",
  "Ignore case",
  nil,
  "搜索时忽略字母大小写。",
  "Match letters regardless of case."
)
add(
  7,
  "search.smartcase",
  "智能大小写",
  "Smart case",
  nil,
  "开启忽略大小写后，含大写字母的搜索仍区分大小写。",
  "Uppercase in a pattern overrides ignore case."
)
add(
  7,
  "search.hlsearch",
  "高亮搜索结果",
  "Highlight matches",
  nil,
  "高亮所有匹配项。",
  "Highlight all matches."
)
add(
  7,
  "search.wrapscan",
  "循环搜索",
  "Wrap search",
  nil,
  "搜索到文件末尾后从头继续。",
  "Continue searching at the other end."
)
local split = { "分屏方向", "Splits" }
add(
  7,
  "search.splitright",
  "垂直分屏靠右",
  "Split right",
  nil,
  "垂直分屏默认在右侧打开。",
  "Open vertical splits on the right.",
  split
)
add(
  7,
  "search.splitbelow",
  "水平分屏靠下",
  "Split below",
  nil,
  "水平分屏默认在下方打开。",
  "Open horizontal splits below.",
  split
)
add(
  8,
  "diag.virtual_text",
  "行内诊断",
  "Inline diagnostics",
  nil,
  "在代码行末显示诊断信息。",
  "Show diagnostics at the end of lines."
)
add(
  8,
  "diag.signs",
  "诊断图标",
  "Diagnostic signs",
  nil,
  "在行号旁显示诊断级别图标。",
  "Show severity icons beside line numbers."
)
add(
  8,
  "diag.underline",
  "诊断下划线",
  "Underline issues",
  nil,
  "在有问题的文本下方标记。",
  "Underline affected text."
)
add(
  8,
  "diag.update_in_insert",
  "插入模式更新",
  "Update in insert",
  nil,
  "输入时刷新诊断，关闭则退出插入模式后刷新。",
  "Refresh while typing or after leaving insert mode."
)
add(
  8,
  "diag.level",
  "最低显示级别",
  "Minimum severity",
  {
    { "HINT", "提示", "Hint" },
    { "INFO", "信息", "Info" },
    { "WARN", "警告", "Warning" },
    {
      "ERROR",
      "错误",
      "Error",
    },
  },
  "筛选行内文字、图标和下划线，不删除诊断。",
  "Filter inline text, signs and underlines without deleting results."
)
add(
  9,
  "git.signcolumn",
  "修改标记",
  "Change signs",
  nil,
  "在行号旁标记新增、修改和删除。",
  "Show changes in the sign column."
)
add(
  9,
  "git.numhl",
  "行号着色",
  "Color line numbers",
  nil,
  "按改动类型高亮行号。",
  "Color line numbers by change type."
)
add(
  9,
  "git.delete",
  "删除标记",
  "Deletion marker",
  { { "−", "短横线", "Dash" }, { "▸", "三角形", "Triangle" }, { "_", "下划线", "Underline" } },
  "更改行号旁已删除行的标记。",
  "Choose a sign for deleted lines."
)
add(
  9,
  "git.current_line_blame",
  "当前行提交信息",
  "Line blame",
  nil,
  "显示当前行的最近提交者和时间。",
  "Show author and time for the current line."
)
add(
  9,
  "git.delay",
  "提交信息延迟",
  "Blame delay",
  range(0, 5000, " ms"),
  "光标停留多久后显示提交信息。",
  "Delay before showing line blame."
)
add(
  10,
  "md.enabled",
  "实时渲染",
  "Live rendering",
  nil,
  "控制 Markdown 文件的行内渲染。",
  "Render Markdown inside the buffer."
)
add(
  10,
  "md.heading",
  "标题样式",
  "Heading style",
  { { "raw", "源码", "Source" }, { "block", "紧凑", "Block" }, { "full", "整行", "Full width" } },
  "选择标题背景覆盖范围。",
  "Choose the width of rendered headings."
)
add(10, "md.code", "代码块", "Code blocks", nil, "渲染围栏代码块。", "Render fenced code blocks.")
add(
  10,
  "md.pipe_table",
  "表格渲染",
  "Tables",
  nil,
  "对齐并绘制 Markdown 表格。",
  "Align and decorate Markdown tables."
)
add(10, "md.checkbox", "复选框", "Checkboxes", nil, "用图标显示任务状态。", "Show task status as icons.")
add(
  10,
  "md.source",
  "插入时显示源码",
  "Source on insert",
  nil,
  "关闭时插入模式也保留渲染。",
  "Disable to keep rendering in insert mode."
)
add(
  11,
  "ai.cli",
  "默认 CLI",
  "Default CLI",
  { { "codex", "Codex" }, { "claude", "Claude" }, { "gemini", "Gemini" } },
  "Space a a 打开指定工具，需已安装。",
  "Space a a opens the selected installed tool."
)
add(
  11,
  "ai.side",
  "侧栏方向",
  "Sidebar side",
  { { "left", "左侧", "Left" }, { "right", "右侧", "Right" } },
  "新建面板列时使用，已有会话不移动。",
  "Applies to new columns only."
)
add(
  11,
  "ai.copilot",
  "Copilot 补全",
  "Copilot completion",
  nil,
  "控制补全菜单中的 Copilot 来源，需登录。",
  "Include Copilot in the completion menu. Requires login."
)
add(
  12,
  "terminal.height",
  "底部终端高度",
  "Bottom height",
  range(10, 80, "%"),
  "底部终端占编辑区的比例。",
  "Height of new bottom terminals."
)
add(
  12,
  "terminal.border",
  "终端边框",
  "Terminal border",
  border,
  "仅影响浮动终端。",
  "Floating terminals only."
)
add(
  12,
  "terminal.shell",
  "默认 Shell",
  "Shell",
  { { "zsh", "Zsh" }, { "bash", "Bash" }, { "fish", "Fish" }, { "pwsh", "PowerShell" }, { "cmd.exe", "CMD" } },
  "仅影响交互终端，不可用时回退到系统默认。",
  "Interactive shells only. Falls back if unavailable."
)
add(12, "terminal.cwd", "默认工作目录", "Working directory", {
  { "root", "项目根目录", "Project root" },
  { "cwd", "当前目录", "Current directory" },
  { "file", "文件目录", "File directory" },
}, "用于 Ctrl+/、Space t t 和 Space t p。", "For Ctrl+/, Space t t and Space t p.")
add(
  13,
  "notify.position",
  "通知位置",
  "Position",
  { { "top", "右上", "Top right" }, { "bottom", "右下", "Bottom right" } },
  "选择通知堆叠起点。",
  "Choose where notifications stack."
)
add(
  13,
  "notify.timeout",
  "通知时长",
  "Timeout",
  range(500, 15000, " ms"),
  "普通通知自动关闭前的时间。",
  "Time before ordinary notifications disappear."
)
add(13, "notify.level", "最低通知级别", "Minimum level", {
  { "TRACE", "全部", "All" },
  { "INFO", "信息", "Info" },
  { "WARN", "警告", "Warning" },
  {
    "ERROR",
    "错误",
    "Error",
  },
}, "隐藏低于此级别的 Snacks 通知。", "Hide less important Snacks notifications.")
add(
  13,
  "notify.cmdline",
  "命令行样式",
  "Command line",
  { { "cmdline_popup", "浮窗", "Popup" }, { "cmdline", "底部", "Bottom" } },
  "选择 Noice 命令输入位置。",
  "Choose where Noice displays commands."
)
add(
  13,
  "notify.delay",
  "快捷键提示延迟",
  "Which-key delay",
  range(0, 3000, " ms"),
  "按下按键前缀后显示提示的等待时间。",
  "Wait before showing key hints."
)

local disabled =
  { ["ui.crumbs"] = true, ["diag.update_in_insert"] = true, ["git.numhl"] = true, ["git.current_line_blame"] = true }
local sections = {
  ["appearance.theme"] = { "配色", "Colors" },
  ["locale"] = { "界面", "Interface" },
  ["appearance.animation"] = { "标志与动画", "Logo and animation" },
  ["home.stats"] = { "首页内容", "Content" },
  ["ui.tabs"] = { "导航栏", "Navigation" },
  ["ui.indent"] = { "阅读辅助", "Reading" },
  ["editor.numbers"] = { "显示", "Display" },
  ["editor.format"] = { "保存", "Saving" },
  ["indent.shiftwidth"] = { "缩进", "Indentation" },
  ["cmp.menu"] = { "候选菜单", "Suggestions" },
  ["cmp.pairs"] = { "输入", "Typing" },
  ["cmp.docs"] = { "文档", "Documentation" },
  ["search.ignorecase"] = { "搜索", "Search" },
  ["diag.virtual_text"] = { "标记", "Markers" },
  ["diag.update_in_insert"] = { "诊断策略", "Behavior" },
  ["git.signcolumn"] = { "改动", "Changes" },
  ["git.current_line_blame"] = { "提交信息", "Blame" },
  ["md.enabled"] = { "预览", "Preview" },
  ["md.heading"] = { "内容样式", "Elements" },
  ["ai.width"] = { "面板布局", "Panel layout" },
  ["ai.cli"] = { "工具", "Tools" },
  ["terminal.size"] = { "窗口", "Window" },
  ["terminal.shell"] = { "会话", "Session" },
  ["notify.position"] = { "通知", "Notifications" },
  ["notify.cmdline"] = { "交互提示", "Prompts" },
}
local current = {}
M.by_key = {}
for _, field in ipairs(M.items) do
  local k = field.key
  if
    field.options[2] == on
    and field.options[3] == off
    and k ~= "appearance.transparent"
    and k ~= "editor.wrap"
    and k ~= "editor.format"
  then
    field.toggle = not disabled[k]
  end
  current[field.group] = sections[k] or field.section or current[field.group]
  field.section = current[field.group]
  field.when = "restart"
  if k == "appearance.theme" or k == "appearance.transparent" or k == "editor.numbers" or k == "editor.wrap" then
    field.when = "preview"
  elseif k == "locale" or k == "editor.format" then
    field.when = "save"
  elseif
    k == "appearance.animation"
    or k:match("^terminal%.")
    or k == "ai.side"
    or k == "ai.width"
    or k == "ai.limit"
    or k == "ai.cli"
  then
    field.when = "open"
  end
  M.by_key[k] = field
end
function M.option(field, value)
  local r = field.range
  if r and type(value) == "number" and value % 1 == 0 and value >= r.min and value <= r.max then
    return { value, tostring(value) .. r.unit }
  end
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
