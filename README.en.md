<p align="center">
  <img src="docs/assets/windvim.svg" width="96" height="96" alt="WindVim logo">
</p>

<h1 align="center">WindVim</h1>

<p align="center">
  <a href="README.md">简体中文</a> · <strong>English</strong>
</p>

<p align="center">
  <strong>A LazyVim-based Neovim configuration with bilingual UI, AI sidebars and floating terminals</strong>
</p>

<p align="center">
  <a href="https://www.lazyvim.org/"><img src="https://img.shields.io/badge/Built_with-LazyVim-89b4fa?style=flat-square" alt="Built with LazyVim"></a>
  <a href="docs/WINDOWS.md"><img src="https://img.shields.io/badge/Windows-Neovim_%E2%89%A50.12-0078D4?style=flat-square" alt="Windows · Neovim ≥ 0.12"></a>
  <a href="https://neovim.io/"><img src="https://img.shields.io/badge/Neovim-%E2%89%A50.11.2-a6e3a1?style=flat-square&amp;logo=neovim" alt="Neovim ≥ 0.11.2"></a>
  <img src="https://img.shields.io/badge/UI-Chinese_%2F_English-94e2d5?style=flat-square" alt="Chinese / English">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-cba6f7?style=flat-square" alt="Apache-2.0 License"></a>
</p>

WindVim is a personal Neovim configuration built on [LazyVim](https://github.com/LazyVim/LazyVim), for terminal development with a bilingual interface and AI coding tools. It combines LazyVim's plugin ecosystem, language support and keymaps with a ready-to-use workspace and visual customization.

It runs as the separate `windvim` application alongside your existing Neovim or LazyVim setup. Supports Linux, macOS and native Windows, as well as WSL.

## Features

- **Preferences** — Press `w` then `s` on the dashboard or run `:WindVimSettings` to preview themes and save editor, AI sidebar and terminal preferences.
- **WindVim Manager** — Press `w` on the dashboard or run `:WindVim` to inspect conflicts, stash local edits, update plugins or restore a version snapshot.
- **Chinese / English UI**: switch the dashboard, key hints, plugin manager and common pickers at any time. Your choice is saved; file contents, paths and commands stay intact.
- **AI CLI sidebars**: use installed tools such as Codex and Claude through Sidekick, with multiple panels stacked in one column.
- **Terminals and navigation**: a centered floating terminal, file explorer, project search, Bufferline and Dropbar, with familiar LazyVim controls.
- **Custom visuals**: light and dark Catppuccin themes with [terminal-native transparency](docs/TRANSPARENCY.md), Markdown rendering and an animated dashboard with a colorful W, shaded wind rings and moving particles.
- **Independent configuration**: the installer protects existing directories and backs them up before an explicit overwrite. Themes, keymaps and the local translation layer are easy to customize.

![WindVim animated dashboard in English](docs/screenshots/dashboard-animation-en.gif)

Stack Claude Code and Codex on the right while keeping the file tree and main workspace visible:

![WindVim with Claude Code and Codex stacked on the right](docs/screenshots/ai-workspace-en.png)

Open a project to browse key hints beside your code or manage extensions in the plugin manager:

![English key hints in a project](docs/screenshots/which-key-en.png)

![English plugin manager](docs/screenshots/lazy-en.png)

See the [gallery](docs/GALLERY.en.md) for more views.

## Install

### Windows (native)

**No need to install Git or Scoop first.**

1. [Download the ZIP](https://github.com/tingfeng347/windvim/archive/refs/heads/main.zip) and choose **Extract All**.
2. Open the extracted folder and double-click **安装 WindVim.cmd** as a regular user.
3. If PowerShell 7 or Scoop is missing, the installer asks before installing each one. Press **Y** to agree or **N** to cancel. For the Scoop prompt, press Enter to confirm. Scoop installs missing tools for your account.
4. When setup finishes, open a new terminal and run `windvim`.

If you already have Git, you can also run these commands in CMD or PowerShell:

```powershell
git clone https://github.com/tingfeng347/windvim.git
cd windvim
.\install.cmd
# Open a new terminal after installation
windvim
```

Missing dependencies are installed through Scoop. Windows requires Neovim ≥ 0.12 for the bundled parser lock. Configuration is isolated in `%LOCALAPPDATA%\windvim`. The first launch requires access to GitHub. Use Windows Terminal with a Nerd Font and matching colors/opacity for the same appearance. See the [Windows guide (Chinese)](docs/WINDOWS.md) for options, updates and uninstalling.

### Linux / macOS / WSL

> **Automatic dependencies**: `./install.sh` detects your platform and installs missing Neovim, Git, `rsync`, search and build tools. System packages on Linux require root or sudo; macOS requires Homebrew first. See the [usage guide (Chinese)](docs/USAGE.md) for supported platforms and optional tools. Cloning requires Git; a source archive is also available.

```bash
git clone https://github.com/tingfeng347/windvim.git
cd windvim
./install.sh
# Open a new terminal after installation
LAZYVIM_LANGUAGE=en windvim
```

The installer uses the independent `~/.config/windvim` directory and automatically adds the launcher directory to your Bash, Zsh or Fish PATH configuration. Open a new terminal and run `windvim`. On Ubuntu / Debian, a missing or outdated Neovim is replaced for WindVim by a checksum-verified official v0.11.5 binary without overwriting the system Neovim. Satisfied dependencies are skipped; use `./install.sh --no-deps` to disable automatic installation. On first launch, plugins are downloaded from GitHub. Use `./install.sh` if you already have the source locally.

`LAZYVIM_LANGUAGE=en` selects English for that launch. To save English as your preference, run `:LazyVimLanguage en` inside WindVim; later launches can use `windvim` without the environment variable.

Installation options, source archive downloads and platform dependencies are covered in the [usage guide (Chinese)](docs/USAGE.md). Copilot and AI CLIs require their own sign-in; regular editing works independently.

## Launch And Use

After installation, open a new terminal and run `windvim` from any directory; you do not need to return to the source checkout:

```bash
# Open the dashboard
windvim

# Start in a project, then press Space followed by e to open the file tree
cd /path/to/your/project
windvim

# Edit a file directly
windvim README.md
```

On Windows, run the command printed by the installer to start immediately. The following PATH and launcher options apply to Linux, macOS and WSL.

The installer cannot change an already open terminal's environment. Use `~/.local/bin/windvim` in that terminal, or open a new terminal and run `windvim`. Existing shell configuration files are backed up before changes, and repeated installations do not add duplicate configuration. Use `--no-path` to skip automatic PATH setup.

For a `--no-launcher` installation, use the installer's `Start:` command, which includes the selected Neovim path and application name. The default `windvim` launcher selects the application name and downloaded Neovim automatically. Keep the same XDG environment variables when launching a custom XDG installation, and use the launcher in your chosen directory if you set `WINDVIM_BIN_DIR`. Keep `NVIM_BIN` set when launching if you chose a custom executable.

The first launch immediately shows WindVim’s colorful animated Chinese homepage while plugins download and build in a background process. Progress and the current task stay visible; the full editor loads in the same window when installation completes. On the dashboard, press `f` to find a file, `n` to create one, or `q` to quit. While editing, press `Esc`, type `:wq` and press Enter to save and close the current window.

Installation runs up to three automatic attempts. If it still fails, the homepage remains available: press `l` for logs, `r` to retry in place, or `q` to quit. The plugin-manager download has a 120-second timeout. See [startup troubleshooting](docs/USAGE.md#首次启动停在空白界面).

## Update

For a Windows ZIP installation, download and extract the new ZIP and run only the second line in that folder. For Git installations, run both lines in the original clone.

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

The previous configuration is backed up before replacement. Manage plugins inside the editor with `:Lazy`.

## Uninstall

Close WindVim, then run from the source checkout:

**Windows (PowerShell 7)**

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ./uninstall.ps1
```

Plugin data is kept by default. Append `-Purge` to remove plugins, cache and state.

**Linux / macOS / WSL**

```bash
./uninstall.sh
# Also remove plugin data, cache and state
./uninstall.sh --purge
```

Uninstall checks ownership before moving the configuration. Keep the original app name and XDG paths for data cleanup. The script moves the configuration and matching launcher to timestamped backups. Plugin data, cache and state are kept unless `--purge` is specified; configuration backups remain. System packages and the downloaded Neovim tools directory are retained. Use `--appname NAME` for a custom installation, or `--no-launcher` to keep the launcher. XDG paths and `WINDVIM_BIN_DIR` are supported.

## Keymaps

The leader key is Space. Other controls follow the [LazyVim default keymaps](https://www.lazyvim.org/keymaps).

| Action | Keymap |
| --- | --- |
| Switch Chinese / English | `<Space>uH` |
| Find files / search text | `<Space>ff` / `<Space>sg` |
| File explorer | `<Space>e` |
| Toggle bottom terminal (project root) | `<Space>tt` |
| Toggle bottom terminal (current working directory) | `<Space>tT` |
| Centered floating terminal | `<Space>tp` |
| Toggle / select AI CLI | `<Space>aa` / `<Space>as` |

## Documentation

- [Gallery](docs/GALLERY.en.md): English key hints, file picker and plugin manager
- [Usage guide (Chinese)](docs/USAGE.md): dependencies, installer options, AI setup, customization, updates and removal
- [Translation plugin (Chinese)](local-plugins/lazyvim-i18n.nvim/README.md): coverage, language switching and custom translations
- [Development and distribution (Chinese)](docs/DEVELOPMENT.md): tests, screenshot recording and source packaging

## License

[Apache-2.0](LICENSE). Based on [LazyVim](https://github.com/LazyVim/LazyVim) and [LazyVim Starter](https://github.com/LazyVim/starter). Thanks to [folke](https://github.com/folke) and all plugin authors; see [NOTICE](NOTICE) for attribution and modifications.
