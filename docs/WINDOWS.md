# Windows 原生使用

[返回首页](../README.md) · [通用快捷键与 AI 使用说明](USAGE.md)

Windows 复用同一套 Lua 配置和插件锁文件：中文 / English 切换、彩色动态首页、Catppuccin 明暗主题、文件树、搜索、补全、Markdown、浮动终端和右侧 AI 面板共用原有实现。平台适配集中在安装器、启动器、PowerShell 终端和首次安装进程。

## 安装

### 第一次安装（无需提前安装 Git 或 Scoop）

1. [下载 WindVim ZIP](https://github.com/tingfeng347/windvim/archive/refs/heads/main.zip)，右键选择“全部解压”，打开解压后的文件夹。
2. 双击 **安装 WindVim.cmd**（隐藏扩展名时显示“安装 WindVim”）。使用普通用户窗口即可。
3. 如果屏幕问是否安装 PowerShell，按 **Y** 同意。若出现系统权限提示，请核对软件名称后再确认。
4. 如果提示缺少 Scoop，先查看列出的工具。输入 **Y** 并按回车，安装器会从 [Scoop 官网](https://scoop.sh/) 下载安装脚本，为当前用户安装 Scoop、更新用户 PATH 并补齐工具。输入 **N** 或直接回车即可取消这一步，已装好的 PowerShell 会保留。已有 Scoop 或所需工具齐全时会跳过这次询问。
5. 等待“安装完成”提示。打开一个新的终端，输入 `windvim` 并按回车。首次启动请保持联网，等待插件下载完成。

如果窗口提示“安装未完成”，请先查看上方的错误信息。若网络中断，恢复连接后重新双击安装。若提示已存在配置，请先阅读下方的更新说明。保留解压目录以便日后卸载。

### 已有 Git 的用户

```powershell
git clone https://github.com/tingfeng347/windvim.git
cd windvim
.\install.cmd
```

可从 CMD、Windows PowerShell 5.1 或 PowerShell 7 运行 `.\install.cmd`。已有 PowerShell 7 或更高版本时直接复用。5.1 仅可用来启动安装入口，WindVim 的安装逻辑、启动器和内置终端使用新版 PowerShell。

若未找到可用的 `pwsh.exe`，安装入口会询问 `Install the latest stable PowerShell now? [Y,N]`。按 `Y` 后才会调用 WinGet 安装稳定版 `Microsoft.PowerShell`，保留 5.1。按 `N` 或输入流关闭时退出。系统可能另行要求确认权限或协议。安装成功后会重新检测并继续。若缺少 WinGet 或仍未检测到新版，请按 [微软安装说明](https://learn.microsoft.com/zh-cn/powershell/scripting/install/install-powershell-on-windows) 安装，重开终端再运行 `.\install.cmd`。

`-ExecutionPolicy Bypass` 仅对该进程生效，不修改系统执行策略。

安装器通过 Scoop main 仓库补齐 Git、Neovim、ripgrep、fd、Node.js LTS、Tree-sitter CLI 和缺少的 C 编译器（GCC），并检查 `pwsh`、`curl.exe`、`tar.exe`。缺少 lazygit 时会按需添加 Scoop extras 仓库并安装 extras/lazygit。当前锁定的语法插件要求 **Neovim ≥ 0.12.0**。64 位 Neovim 需要匹配架构的编译器，32 位 MinGW 不满足要求。已有旧版 Neovim 时先升级，或用 `NVIM_BIN` 指定合适的可执行文件。

依赖自行准备时用 `-NoDeps`，此时检查 Neovim、Git、rg、fd、Node.js、PowerShell 和 Windows 下载/解包工具；Tree-sitter CLI、编译器和 lazygit 由你管理。使用此选项时不会询问安装 Scoop。

安装后打开新终端，进入项目目录运行 `windvim`。当前终端可直接运行安装器打印的 `Start now:` 命令。首次启动先显示动态中文首页，再后台下载插件并进入完整界面，需要能访问 GitHub。

## 保持界面和操作一致

- Windows Terminal 选择 Nerd Font，字号、配色、背景色和不透明度与原终端一致。透明与模糊交给 Windows Terminal 的[原生亚克力效果](TRANSPARENCY.md#windows-terminal)，WindVim 不提供重复开关。字体可按需用 `scoop bucket add nerd-fonts`、`scoop install nerd-fonts/JetBrainsMono-NF` 安装。
- 中文字形需要可用的中文字体；图标显示方框时检查终端实际使用的字体。
- 底部与浮动终端使用 PowerShell 7，`:!` 命令输出按 UTF-8 处理。Windows 终端运行 PowerShell 命令，Linux 命令在 WSL 使用。
- AI CLI 需在 Windows 普通终端中可运行并完成登录，然后用 `<Space>as` 选择。右侧堆叠与快捷键共用原有实现。安装器不复制 WSL / Linux 的工具或登录状态。
- 中英文切换 `<Space>uH`，浮动终端 `<Space>tp`，文件树 `<Space>e`，查找文件 / 文本 `<Space>ff` / `<Space>sg`。

## 目录与选项

| 内容 | Windows 默认路径 |
| --- | --- |
| 配置 | `%LOCALAPPDATA%\windvim` |
| 插件数据与状态 | `%LOCALAPPDATA%\windvim-data` |
| 缓存 | `%TEMP%\windvim` |
| 启动器 | `%LOCALAPPDATA%\WindVim-tools\bin\windvim.cmd` |

`windvim.cmd` 调用同目录的 `windvim-launch.ps1`，用 PowerShell 7 将参数传给 Neovim。应用名仅作用于子进程，支持带空格和中文的路径。默认把启动器目录追加到用户 PATH，已打开的其他终端需要重开。

| 选项 | 行为 |
| --- | --- |
| `-Force` | 已有配置与启动器先移到带时间戳的备份再更新 |
| `-AppName windvim-test` | 使用独立应用名 |
| `-NoLauncher` | 只复制配置并打印手动启动命令 |
| `-NoPath` | 不修改用户 PATH |
| `-NoDeps` | 不自动安装依赖 |

支持 `XDG_CONFIG_HOME`、`XDG_DATA_HOME`、`XDG_STATE_HOME`、`XDG_CACHE_HOME`、`WINDVIM_BIN_DIR` 和 `NVIM_BIN`。路径必须绝对；启动和卸载需保留相同的自定义 XDG 变量。Windows 的 data / state 目录加 `-data`，cache 不加。安装与卸载拒绝遍历目标中的符号链接 / junction。

## 更新与卸载

通过 ZIP 安装的用户请下载并解压新版，在新目录打开终端，执行下面的第二行即可。通过 Git 安装的用户在原源码目录执行两行：

```powershell
git pull --ff-only
.\install.cmd -Force
```

退出 WindVim 后卸载：

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ./uninstall.ps1
# 同时删除该应用插件、状态和缓存，保留配置备份
pwsh -NoProfile -ExecutionPolicy Bypass -File ./uninstall.ps1 -Purge
```

安装器在配置目录写入 `.windvim-owner`，记录应用名和可清理的数据路径。旧版通过 `NOTICE` 和 `lua/windvim/first_run.lua` 识别。普通卸载在保留的数据目录写入 `.windvim-retained`，便于后续单独清理。无法确认归属时，`-Purge` 会停止。请检查应用名和 XDG 路径。

部署过程中启动器或 PATH 设置失败时，安装器会尝试恢复原配置和启动器，并将已部署的新文件移至带 `.failed.` 的路径。已安装的依赖保留。

卸载只备份所选应用配置与匹配的启动器，保留其他应用、系统依赖、AI 登录状态和共享 PATH 目录。自定义应用名使用 `-AppName NAME`，保留启动器使用 `-NoLauncher`。WSL 仍使用 `install.sh`，分别管理插件、语言服务器、终端和 AI CLI。
