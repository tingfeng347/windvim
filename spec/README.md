# WindVim 开发规格

[可视化设置中心](06-modules/settings/spec.md)（2026-12-24，首版已实现）。

当前变更（2026-12-16）：Windows 原生安装、启动、卸载与 PowerShell 终端适配，复用原有界面和功能；代码完成，原生针对性验收通过，全插件网络首次安装仍受 GitHub 下载和 Copilot 目录 ACL 环境错误阻塞。范围及验收见[独立项目模块](06-modules/distribution/spec.md#2026-12-16--windows-原生支持)。

最近完成（2026-11-09）：补查汉化并修复审查发现的命令列误译、双语搜索与覆盖盲区，完成本机同步；详见[汉化模块](06-modules/i18n/spec.md#2026-11-09--审查问题修复)。

2026-11-25：`<Space>tp` 浮动终端的 Esc 完整交给 Codex 等 CLI，返回编辑器使用 `Ctrl+/` 隐藏并保留会话；本机配置已同步，详见[界面模块](06-modules/presentation/spec.md)。

2026-11-18：右侧 CLI 面板的滚轮/拖动重新交给 CLI（终端普通模式下重放鼠标事件），并按窗口尺寸重同步 PTY，面板画面不再被 Neovim 推走或留白；详见[界面模块](06-modules/presentation/spec.md)。

2026-11-08：Claude 侧栏改用全屏渲染，消除输入框下方空白；真实 CLI 缩放/堆叠验收与本机同步完成，详见[界面模块](06-modules/presentation/spec.md)。

当前状态：首次启动改为先显示彩色中文动态首页，再在后台安装插件并原地进入完整配置；详见独立项目模块的 2026-10-23 记录。此前已完成：独立展示不带目录树的彩色动态启动页，代码编辑与搜索预览保留 WindVim 项目目录树，README 和图库改为全宽截图；录制与回归检查通过，保留本机配置和 dotfiles。

- [原始输入](01-inputs/user-prompts.md)
- [项目标识与 README](06-modules/presentation/spec.md)
- [独立项目与验收](06-modules/distribution/spec.md)
- [汉化方案与原始验证](06-modules/i18n/spec.md)
- [汉化插件使用与维护](../local-plugins/lazyvim-i18n.nvim/README.md)
