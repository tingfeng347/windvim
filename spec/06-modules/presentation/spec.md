# 项目标识与 README

## 2026-11-25 · 浮动终端的 Esc 与 CLI 分离

- 目标：在 `<Space>tp` 中运行 Codex 时，返回编辑器不向 CLI 发送 Esc、不打断任务；CLI 自己仍能接收单次和连续 Esc。
- 原因：Snacks 默认 `term_normal` 在第一次 Esc 时立即转发给 PTY，200ms 内的第二次 Esc 才执行 `stopinsert`；因此用双 Esc 返回 Neovim 之前，CLI 已经收到一次 Esc。
- 实现：仅在浮动终端的 `win.keys` 设置 `term_normal = false`，Esc 完整交给 CLI；沿用 LazyVim 的 `Ctrl+/` / `Ctrl+_` 隐藏浮窗，`<Space>tp` 恢复原进程。`Ctrl+\`、`Ctrl+n` 仍为终端普通模式入口，随后可按 `q` 隐藏。底部终端与 Sidekick 不变。
- 验收入口：`uv run --with pynvim python tests/test_terminal.py -v`，真实 Neovim UI + Snacks + LazyVim 映射 + 原始 PTY 接收器；模型请求不在验证范围内。修复前三次 Esc 仅收到两次并进入普通模式，断言失败；修复后三次全部传入且维持终端模式。`Ctrl+/` / `Ctrl+_` 隐藏及重开不发送输入、保留相同进程和缓冲区，原生 `Ctrl+\`、`Ctrl+n` 后按 `q` 仍可隐藏。
- 检查：32 个 Lua / 3 个 JSON 与 `git diff --check` 通过；全量 48 项测试中 46 项通过，下载目录清理测试的 7 个子场景失败，另有 1 项首次启动测试超时。这两项在修改前 `7722b2b` 的隔离源码副本中原样复现，日志位于忽略目录 `.tests/terminal/baseline.log`，本轮不修改安装和启动逻辑。按规范与需求直接自审，不使用独立代理。
- 状态：映射与中英文使用文档完成；本机仅同步 `~/.config/windvim/lua/plugins/terminal.lua`，同步前确认与仓库原版一致，同步后逐字节核对，并对安装后的文件重跑 PTY 回归通过。备份位于 `~/.config/windvim.backups/20261125-105704/lua/plugins/terminal.lua`；新映射重启 WindVim 后生效，当前会话已可直接用 `Ctrl+/` 隐藏，等 CLI 任务完成后再重启。

## 2026-11-18 · 右侧 CLI 面板的鼠标与 PTY 尺寸

- 目标：右侧终端面板里滚轮/拖动只滚动 CLI 的对话，面板画面本身不被 Neovim 推走或选中；顺手修掉 CLI 只画上半屏、下方留白的状态。
- 原因：面板在 Neovim 的终端普通模式（按过 `Esc`，或焦点在编辑器窗口）时，鼠标事件由 Neovim 处理：滚轮滚动终端缓冲区的视口、左键拖动变成可视模式选区，CLI 收不到事件。Codex 0.169.1 的 TUI 自带指针捕获（拖选复制），事件到不了它这里就什么都不滚。
- 实现（`lua/plugins/sidekick.lua`）：
  - `sidekick_terminal` 缓冲区在普通模式下把 `<ScrollWheelUp/Down>`、`<LeftMouse>` 重放给 CLI：先 `startinsert` 回到终端模式，再按原屏幕坐标调用 `nvim_input_mouse`，恢复 Neovim 原本的转发路径。
  - 新增 `sync_panel_size`：面板缓冲区行数少于窗口高度（全屏 TUI 应恰好填满 PTY）时用 `jobresize` 把窗口尺寸重新推给 PTY，CLI 随即重绘整个面板；挂在 `BufWinEnter`/`WinClosed`/`WinResized`/`VimResized` 上。
- 验证：真实 WindVim 配置 + tmux 200×70 中，启用鼠标的假 TUI 在按 `Esc` 后收到 `<64;17;20M`（滚轮）与 `<0;27;25M`（左键）；真实 `codex resume --last`（v0.169.1）在普通模式下滚轮能上滚对话，出现 `↓ Back to bottom · esc`。PTY 尺寸失配用 `jobresize` 人为制造（68×66 → 20×30），修复前画面停在左上留白，`jobresize` 与「窗口高度 −1/+1 + redraw」都能让 CLI 重绘满屏，最终采用前者（无闪烁）。
- 状态：仓库与本机 `~/.config/windvim` 同步；备份 `~/.config/windvim.backups/20261118-105833/lua/plugins/sidekick.lua`。已开着的 CLI 会话不需要重启，新映射对现有缓冲区生效（FileType 在面板创建时挂载，重启 WindVim 后同样生效）。

## 2026-11-08 · Claude 侧栏底部空白

- 目标：右侧 Claude 的输入框和状态栏固定在面板底部；修复仓库并同步本机配置。
- 原因：Claude 经典渲染模式将短会话和输入框从顶部连续排列；实机窗口与 PTY 均为 25 × 57，空白并非尺寸不同步。真实附加 UI 的独立 Sidekick/Claude 复现中，25 行面板下方有 14 行空白。
- 实现：通过 Sidekick 的 Claude 工具环境启用 `CLAUDE_CODE_NO_FLICKER=1`，使用官方全屏渲染；只作用于 WindVim 启动的 Claude。
- 验收入口：`uv run --with pynvim python .tests/sidekick/run.py`，使用已安装 Sidekick 与真实 Claude v2.1.311，只检查欢迎页，不提交模型请求。修复前断言失败（14 行底部空白）；使用安装后的配置复验，初始、缩小至 15 行、放大至 30 行、隐藏/重开、三面板及恢复两面板这六种场景均为 0 行底部空白。隐藏/重开未重启进程，三面板保持同列堆叠。
- 验证：32 个 Lua 文件与 3 个 JSON 检查、`git diff --check` 通过；真实附加 UI 导出的 `.tests/sidekick/after.png` 已查看，输入框和状态栏位于面板底部。规范与需求自审通过。
- 状态：代码与本机同步完成；仅部署变动的 `lua/plugins/sidekick.lua`，逐字节核对一致，保留本机较新的插件锁定版本。原文件备份为 `~/.config/windvim.backups/20261108-092330/sidekick.lua`。已有会话仍使用旧渲染模式，需重启 WindVim 并重新启动 Claude 会话；保留当前未提交的输入。
- 依据：[Claude 官方全屏渲染文档](https://code.claude.com/docs/en/fullscreen)说明输入框固定在底部，支持通过此环境变量启用。

## 2026-10-31 · 原生右键菜单文字透叠修复

- 用户截图显示原生 PopUp 菜单文字与底层代码重叠；目标是右键菜单有完整不透明背景，编辑区和 Blink 补全外观保持原样。
- 原因：透明主题覆盖将 `Pmenu` 等菜单背景清空，同时 LazyVim 默认 `pumblend=10` 会将底层字符混入菜单。
- 实现：原生菜单及选中项、边框、辅助文字与滚动条使用实色背景，关闭 `pumblend`；沿用原有主题/窗口事件确保覆盖持续生效。
- 验证：`python3 -m unittest discover -s tests -p test_popup.py -v` 修复前报 `Pmenu has no background`，修复后通过；覆盖主题切换、VeryLazy、WinNew 和编辑区/Blink 透明度保留。32 个 Lua / 3 个 JSON 与 diff 空白检查通过。
- 实际附加 Neovim UI 中通过右键鼠标事件复现并截图，修复前底层字符透出，修复后整块菜单完整遮挡底层文字；前后截图位于忽略目录 `.tests/popup/`。
- 状态：代码、回归与本机部署完成。通过 `./install.sh --force --no-deps --no-path` 同步；安装文件逐字节一致，加载安装后的文件验证 `pumblend=0` 与菜单背景 `#1E1E2F` 通过。旧配置备份为 `~/.config/windvim.backup.20261031-001506.973691`，重启 WindVim 生效。

## 2026-10-30 · 终端快捷键归类

- 目标：将底部终端从 `<Space>ft` / `<Space>fT` 移到 `<Space>tt` / `<Space>tT`，分别保持项目根目录、当前工作目录语义；移除旧入口。
- `<Space>t` 菜单命名为「终端」，保留 `<Space>tp` 浮动终端与 `Ctrl+/` 行为。
- 任务：修改映射、菜单与中英文文档；用真实 Snacks 终端检查布局、目录、切换及浮窗独立性，并检查 Lua / JSON。
- 状态：代码完成；32 个 Lua / 3 个 JSON 与 `git diff --check` 通过。
- 验证：隔离运行真实 Snacks，通过新映射检查底部布局、根目录参数、当前目录 shell 进程、隐藏/重开、浮窗独立性和旧入口移除；菜单配置为 `terminal`，对应已有「终端」翻译。根目录提供者使用替身，未验证完整 LazyVim UI；完整启动尝试因 Copilot 语言服务器下载超时未完成。验证脚本位于忽略目录 `.tests/terminal/verify.lua`。
- `Ctrl+/` 的默认映射未改。
- 用户随后授权同步本机：已运行 `./install.sh --force --no-deps --no-path` 部署至 `~/.config/windvim`，快捷键、终端、菜单与词典文件逐字节核对一致；启动器语法检查通过。原配置备份为 `~/.config/windvim.backup.20261030-235434.968054`，启动器有同时间戳备份。重启 WindVim 后加载新映射。

规格：有效；实现：代码完成；验收：通过（含动态标识与 GitHub 安装说明，2026-10-22）。

- 仅修改 WindVim 项目。保留本机已安装的 LazyVim / WindVim 配置与 dotfiles 模块。
- 启动页人像替换为 W 与风线组成的专属字符标识；README 使用相同风格的 SVG 小图标。
- 参考 https://github.com/tingfeng347/mactools 的 README：居中图标、标题、徽标，简短介绍与截图、安装、快捷键、文档、许可。
- 详细依赖、安装参数、AI、更新与卸载移入 docs/USAGE.md；截图集移入 docs/GALLERY.md；开发、截图复现与分发移入 docs/DEVELOPMENT.md。
- 使用临时 XDG 路径与已有插件缓存验证实际 UI，重拍演示截图；原安装目录以改动前后文件摘要验证不变。
- 验证 Lua / JSON、Markdown 本地引用及新旧语言启动页；在窄窗口确认图形隐藏后菜单可用。

## 验收结果

- `scripts/check.lua`：25 个 Lua 文件、3 个 JSON 文件读取通过；本地 Markdown 链接和图片路径全部有效，`git diff --check` 通过。
- 通过安装器复制到临时 XDG 路径，复用已安装插件缓存，真实 Neovim UI 集成返回 PASS。140 / 80 列显示新 W 标识；33 列隐藏标识后保留可用菜单。
- 五张演示截图重新导出；中英文启动页、快捷键菜单与 80 / 33 列额外截图已查看。SVG 项目标志已渲染查看。
- 修改前后对 `~/.config/lazyvim`、已有 `~/.config/windvim`（若存在）与 dotfiles 的 LazyVim 模块逐文件 SHA-256 比对一致；未向它们部署。
- README 从 166 行缩减到 57 行。详细使用、图库、开发与分发各有独立文档；保留 LazyVim 引用、徽标及许可证入口。
- 变更自审范围为本轮品牌与文档文件；不改安装器、插件版本或其他功能。全新网络下载限制沿用独立项目验收记录。

## 本轮追加

- README 适当增加定位、功能与多图介绍，保留精简结构；加入计划 GitHub 地址的克隆安装与更新命令，源码包安装放 docs/USAGE.md。
- 用户仍计划日后发布；本轮不创建远端、不推送，文档明确远程命令在公开后生效。
- 动态标识：原生终端字符绘制有明暗深度的 W、风环与粒子，120ms 一帧，固定区域覆盖层；避免重建菜单和移动光标。
- 打开其他面板、离开启动页、终端失焦或窗口尺寸不足时暂停；提供 WINDVIM_ANIMATION=0 静态模式。
- 延续本机配置不修改的边界。验证帧变化、菜单稳定、暂停恢复、静态/小屏模式并录制真实 UI 动图。

## 动态标识与远程安装验收

- `lua/windvim/logo.lua` 绘制深度着色的 W、风环与流动粒子，48 帧循环、每帧 120ms。覆盖层更新不重写缓冲区，不重新绑定菜单。
- 真实附加 UI 测试通过：帧会变化，菜单光标与缓冲区 changedtick 保持稳定；插件浮窗与终端失焦时暂停，关闭浮窗/恢复焦点后继续；40 列或 28 行使用静态标识；WINDVIM_ANIMATION=0 和 NO_COLOR 均停止动效。
- 在隔离 XDG 安装中以动画与 NO_COLOR 两种模式分别运行完整 UI 集成，均返回 PASS。首次测试受到工具进程自带 NO_COLOR=1 的影响；显式清除该测试子进程变量后录制动态版本，保留 NO_COLOR 回归验证。
- 真实 UI 动图为 `docs/screenshots/dashboard-animation.gif`，48 帧、120ms/帧，约 950KiB；README 和图库均引用该动图，静态截图同步更新。
- README 为 90 行，增加定位、五项功能、多图预览以及 GitHub 克隆安装和 git pull 更新。使用说明补充 GitHub main.tar.gz 下载方式；维护者发布步骤位于开发文档。
- 计划仓库 `tingfeng347/windvim` 尚未公开，未进行远端请求安装验证；文档明确命令在公开后生效。本轮不创建远端、不推送。
- 26 个 Lua 文件 / 3 个 JSON 检查、7 项安装行为测试、本地 Markdown 引用和 git diff --check 通过；原配置与 dotfiles 模块文件摘要一致。
- 本轮实现参考 Jcode 的终端立体动效方向（https://github.com/1jehuang/jcode），图形与渲染代码为 WindVim 独立实现，未复制其标识或源码。动画设计与验证采用 impeccable 指引，自审未使用独立代理。

## 彩色标识追加

- W 主体使用薄荷青 → 天蓝 → 鸢尾紫 → 柔粉的固定空间配色，保留五档深度明暗；风环降低亮度，粒子使用暖金色。静态 SVG 标识沿用同一色板。
- 保留图形、动画与菜单行为，只改变 WindVim 项目配色；本机配置和 dotfiles 保持不变。
- 验证：26 个 Lua 文件 / 3 个 JSON 检查与实际 UI 集成通过，重录 48 帧动图并同步截图；实际终端界面及 SVG 图标已查看。60 档主体颜色相对 Catppuccin 背景的最低对比度为 4.03:1；本地链接与原配置摘要检查通过。

## 项目演示追加

- 演示打开 WindVim 自身的项目，左侧真实目录树，右侧展示启动页或源码。搜索预览选择 logo.lua，避免预览 LICENSE。
- README 和图库使用全宽图片，移除过小的并排缩略图；汉化测试与文档演示录制使用独立入口。
- 在临时项目克隆与独立 XDG 配置中录制，保留原本机配置和 dotfiles。
- 验证：项目演示脚本返回 PASS，实际查看目录树与彩色启动页、源码编辑、中文快捷键、Lua 代码搜索预览；六张静态图与 48 帧动图已更新。图片尺寸为 1584 × 950，全宽展示。
- 新增 `scripts/screenshots.py` / `scripts/screenshots.lua`，在临时克隆与隔离配置中复现同一项目场景；按真实屏幕字符与高亮属性捕获。逐帧确认与字形缓存保证录制完成并避免旧图片残留；录制中只在临时进程关闭通知浮层。
- 原汉化 UI 测试仍返回 PASS；27 个 Lua 文件 / 3 个 JSON、Python 编译及 Markdown 本地引用检查通过；生产配置文件无改动，本机配置和 dotfiles 摘要一致。

## 独立首页保留

- 首页恢复彩色标识版本的原始中英文截图与 48 帧动图，不带左侧目录树；不修改启动页实现。
- 项目目录树仅用于源码编辑、快捷键菜单与文件搜索演示，保留这些已录制的图片。
- 录制脚本先捕获初始独立启动页，再打开项目文件和目录树，避免重建启动页。
- 验证：调整后的实际 UI 录制返回 PASS；最终首页素材与 `9600ec6` 逐字节一致，其他项目演示图片与本轮前一致。27 个 Lua / 3 个 JSON 检查及本地 Markdown 引用通过；本机配置与 dotfiles 模块的文件摘要（排除 Git 元数据）一致。

## 双语 README 与演示同步

- 新增 `README.en.md` 与 `docs/GALLERY.en.md`，中英文页面互相链接；详细中文文档在英文入口明确标注语言。
- README 用快捷键菜单替换纯代码编辑，用插件管理替换文件搜索演示；中文图片保留原有素材。
- 英文页面使用独立的 48 帧英文首页动图、英文快捷键菜单与插件管理截图；英文图库另包含英文文件搜索。
- 扩展真实 UI 捕获器以分别导出中英文动图；录制中验证英文启动页、菜单和插件管理标签，实际录制返回 PASS。
- 启动页实现、本机配置和 dotfiles 模块不作修改；既有中文首页动图与项目截图保持逐字节一致。
- 验收：27 个 Lua / 3 个 JSON、Python 语法及双语文档本地引用检查通过；英文 GIF 为 48 帧循环。英文画面已查看；原有中文素材与本机配置摘要核对一致。
