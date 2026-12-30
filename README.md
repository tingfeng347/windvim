<p align="center">
  <img src="docs/assets/windvim.svg" width="96" height="96" alt="WindVim logo">
</p>

<h1 align="center">WindVim</h1>

<p align="center">
  <strong>简体中文</strong> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <strong>基于 LazyVim 的 Neovim 配置 — 中文界面、AI 侧栏与浮动终端</strong>
</p>

<p align="center">
  <a href="https://www.lazyvim.org/"><img src="https://img.shields.io/badge/Built_with-LazyVim-89b4fa?style=flat-square" alt="Built with LazyVim"></a>
  <a href="docs/WINDOWS.md"><img src="https://img.shields.io/badge/Windows-Neovim_%E2%89%A50.12-0078D4?style=flat-square" alt="Windows · Neovim ≥ 0.12"></a>
  <a href="https://neovim.io/"><img src="https://img.shields.io/badge/Neovim-%E2%89%A50.11.2-a6e3a1?style=flat-square&amp;logo=neovim" alt="Neovim ≥ 0.11.2"></a>
  <img src="https://img.shields.io/badge/UI-%E4%B8%AD%E6%96%87_%2F_English-94e2d5?style=flat-square" alt="中文 / English">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-cba6f7?style=flat-square" alt="Apache-2.0 License"></a>
</p>

WindVim 是基于 [LazyVim](https://github.com/LazyVim/LazyVim) 的个人定制 Neovim 配置，面向习惯终端开发、希望使用中文界面并结合 AI 编程工具的用户。沿用 LazyVim 的插件生态、语言支持与快捷键，再加入一套可以直接使用的界面与工作区配置。

默认以独立应用 `windvim` 运行，可以和已有的 Neovim / LazyVim 并存。支持 Linux、macOS 和 Windows 原生运行，也可以在 WSL 中使用。

## 特性

- **偏好设置**：首页依次按 `w`、`s` 或执行 `:WindVimSettings`，预览深浅主题，调整编辑器、AI 面板和浮动终端，保存后重启仍生效。[快捷键与恢复方法](docs/USAGE.md#偏好设置)
- **管理中心**：首页按 `w` 或执行 `:WindVim`，检查插件冲突、备份本地改动、更新插件或从快照回滚。[使用说明](docs/USAGE.md#管理中心)
- **中文 / English 随时切换**：覆盖快捷键菜单、插件管理、常用选择器和启动页，切换后记住选择；文件内容、路径与命令保留原文。
- **AI CLI 侧栏**：通过 Sidekick 接入已安装的 Codex、Claude 等 CLI，支持同一列堆叠多个面板，方便边看代码边协作。
- **浮动终端与导航**：居中圆角终端、文件浏览器、项目搜索、Bufferline 与 Dropbar，沿用熟悉的 LazyVim 操作方式。
- **完整的视觉定制**：Catppuccin 明暗主题、[透明背景与原生模糊](docs/TRANSPARENCY.md)、Markdown 渲染与专属动态启动页，彩色 W 标识搭配有深度的风环与流动粒子。
- **配置独立、方便修改**：安装时保护已有目录，显式覆盖会先备份；主题、快捷键与本地汉化层都可单独调整。

![WindVim 动态启动页](docs/screenshots/dashboard-animation.gif)

右侧可同时打开 Claude Code 和 Codex，左侧保留文件树与主工作区：

![WindVim 右侧堆叠 Claude Code 与 Codex 面板](docs/screenshots/ai-workspace-zh.png)

打开项目后，在代码旁查看中文快捷键菜单，或通过插件管理面板维护扩展：

![项目中的中文快捷键菜单](docs/screenshots/which-key-zh.png)

![中文插件管理](docs/screenshots/lazy-zh.png)

### Kitty 透明背景

在 Kitty 中打开透明背景后，WindVim 会保留终端自身的背景和不透明度。浅色 Latte 与深色 Mocha 都支持透明显示：

<p>
  <img src="docs/screenshots/kitty-light-transparent.png" alt="Kitty 中的 WindVim 浅色透明背景" width="49%">
  <img src="docs/screenshots/kitty-dark-transparent.png" alt="Kitty 中的 WindVim 深色透明背景" width="49%">
</p>

透明度由 Kitty 控制，配置方式和限制见[透明背景与原生模糊](docs/TRANSPARENCY.md)。

更多界面见[截图集](docs/GALLERY.md)。

## 安装

### Windows 原生安装

**第一次安装无需提前准备 Git 或 Scoop。**

1. [下载 ZIP 压缩包](https://github.com/tingfeng347/windvim/archive/refs/heads/main.zip)，右键选择“全部解压”。
2. 打开解压后的文件夹，双击 **安装 WindVim.cmd**，无需以管理员身份运行。
3. 如果缺少 PowerShell 7 或 Scoop，安装器会分别询问。按 **Y** 同意安装，按 **N** 取消。Scoop 用于下载缺少的工具，输入选择后按回车确认。
4. 看到“安装完成”后，打开新终端，输入 `windvim` 并按回车。

已有 Git 的用户也可以在 CMD 或 PowerShell 中执行：

```powershell
git clone https://github.com/tingfeng347/windvim.git
cd windvim
.\install.cmd
# 安装完成后打开新终端
windvim
```

安装器通过 Scoop 补齐依赖，Windows 使用 Neovim ≥ 0.12（匹配当前语法插件锁文件）。配置位于 `%LOCALAPPDATA%\windvim`。首次启动需要访问 GitHub。建议在 Windows Terminal 中选择 Nerd Font，并按需调整配色和透明度。完整步骤、选项与卸载见 [Windows 使用说明](docs/WINDOWS.md)。

### Linux / macOS / WSL

> **自动安装依赖**：`./install.sh` 会识别系统并补齐 Neovim、Git、`rsync`、搜索工具与编译工具。Linux 安装系统包时需要 root 或 sudo；macOS 需先安装 Homebrew。平台范围及可选依赖见[使用说明](docs/USAGE.md#准备依赖)。克隆仓库前需要 Git，也可下载源码压缩包。

从 GitHub 安装：

```bash
git clone https://github.com/tingfeng347/windvim.git
cd windvim
./install.sh
# 安装完成后打开新终端
windvim
```

默认使用独立配置 `~/.config/windvim`，并自动将启动器目录加入 Bash、Zsh 或 Fish 的 PATH 配置。安装后打开新终端，输入 `windvim` 即可启动。Ubuntu / Debian 缺少合适版本的 Neovim 时，会下载并校验官方 v0.11.5 二进制，不覆盖系统 Neovim。依赖已满足时跳过安装；使用 `./install.sh --no-deps` 可关闭自动安装。首次启动自动下载插件，需要能访问 GitHub。已有源码目录时可直接运行 `./install.sh`。

安装选项、源码压缩包下载及各系统依赖见[使用说明](docs/USAGE.md)。Copilot 与 AI CLI 需要各自登录，常规编辑功能可以独立使用。

## 启动与使用

安装完成后打开新终端，即可在任意目录输入 `windvim` 启动，无需回到源码目录：

```bash
# 打开首页
windvim

# 在项目目录中启动，再按空格 e 打开文件树
cd /path/to/your/project
windvim

# 直接编辑文件
windvim README.md
```

在 Windows 上，当前终端可直接运行安装器输出的启动命令。以下 PATH 和启动器选项适用于 Linux、macOS 和 WSL。

安装脚本无法更改已经打开的终端环境；当前终端可先运行 `~/.local/bin/windvim`，或打开新终端后直接运行 `windvim`。Shell 配置修改前会备份，重复安装不会重复添加相同配置。使用 `--no-path` 可跳过自动 PATH 设置。

使用 `--no-launcher` 安装时，执行安装器输出的 `Start:` 命令，其中会包含所选 Neovim 路径和应用名。默认创建的 `windvim` 启动器会自动选择安装时的应用名及下载的 Neovim。自定义 XDG 路径时，启动需使用安装时相同的环境变量；自定义启动器目录则使用该目录中的 `windvim`。使用自定义 `NVIM_BIN` 时，启动时也需保留该变量。

首次启动先显示彩色中文动态首页，后台自动下载和构建插件，显示就绪数量与当前任务；完成后直接进入完整 WindVim，无需反复重启。首页按 `f` 查找文件、`n` 新建文件、`q` 退出；编辑文件时按 `Esc` 后输入 `:wq` 并回车，可保存并关闭当前窗口。

安装失败会自动尝试最多 3 轮；仍有失败时保留首页，按 `l` 查看日志、`r` 原地重试、`q` 退出。插件管理器下载默认 120 秒超时。排查方法见[启动排查与日志](docs/USAGE.md#首次启动停在空白界面)。

## 更新

Windows ZIP 用户请下载并解压新版，在新目录中只运行下方的第二行。Git 用户在原项目目录运行两行：

**Windows (PowerShell 7)**

```powershell
git pull --ff-only
.\install.cmd -Force
```

**Linux / macOS / WSL**

```bash
git pull --ff-only
./install.sh --force
```

更新前会备份旧配置；插件可在编辑器中通过 `:Lazy` 管理。

## 卸载

先退出 WindVim，在项目源码目录执行：

**Windows (PowerShell 7)**

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ./uninstall.ps1
```

默认保留插件数据。若要同时清理插件、缓存和状态，追加 `-Purge`。

**Linux / macOS / WSL**

```bash
./uninstall.sh
# 同时清理插件数据、缓存和状态
./uninstall.sh --purge
```

默认将配置和匹配的启动器移为带时间戳的备份，保留插件数据、缓存和状态；`--purge` 清理这些数据，配置备份仍保留。系统依赖与下载的 Neovim 工具目录保留。自定义安装名使用 `--appname NAME`；`--no-launcher` 保留启动器。脚本支持 XDG 路径和 `WINDVIM_BIN_DIR`，仅处理指定应用，详见[使用说明](docs/USAGE.md#更新定制与卸载)。

## 快捷键

Leader 键是空格，其余操作沿用 [LazyVim 默认快捷键](https://www.lazyvim.org/keymaps)。

| 功能 | 快捷键 |
| --- | --- |
| 切换中文 / English | `<Space>uH` |
| 查找文件 / 搜索文本 | `<Space>ff` / `<Space>sg` |
| 文件浏览器 | `<Space>e` |
| 切换底部终端（项目根目录） | `<Space>tt` |
| 切换底部终端（当前工作目录） | `<Space>tT` |
| 居中浮动终端 | `<Space>tp` |
| 切换 / 选择 AI CLI | `<Space>aa` / `<Space>as` |

## 文档

- [使用说明](docs/USAGE.md)：依赖、安装选项、AI 登录、定制、更新与卸载
- [界面预览](docs/GALLERY.md)：中文菜单、文件选择器、插件管理与英文界面
- [汉化插件](local-plugins/lazyvim-i18n.nvim/README.md)：翻译范围、语言切换与自定义词典
- [开发与分发](docs/DEVELOPMENT.md)：测试、截图复现与源码打包

## 许可

[Apache-2.0](LICENSE)。基于 [LazyVim](https://github.com/LazyVim/LazyVim) 和 [LazyVim Starter](https://github.com/LazyVim/starter)，感谢 [folke](https://github.com/folke) 及各插件作者；来源与修改说明见 [NOTICE](NOTICE)。
