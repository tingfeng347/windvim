# 透明背景与原生模糊

在 `:WindVimSettings` 的「外观与主题」里调整「透明背景」。该项控制内置 Latte 和 Mocha 是否露出终端背景。实际不透明度和模糊由终端、桌面合成器提供。WindVim 不修改终端配置文件，也不启动另一款终端。第三方配色方案保留原生高亮。

| 选项 | 行为 |
| --- | --- |
| 跟随主题 | 直连 Kitty 时使用 Kitty 背景。Linux 其他可读取底色的终端在明暗一致时沿用原背景，其余情况使用实色 |
| 开 | 使用终端背景。在可读取并恢复底色的直连终端临时同步主题底色。不能同步且明暗不匹配时保留实色，避免深底深字或浅底浅字 |
| 关 | 用主题底色填充编辑区和浮窗 |

Windows 和 Windows Terminal 中的 WSL 不显示额外开关，直接使用宿主的外观设置。进入 Kitty 时没有多台终端共享调色板，WindVim 才会使用它的[颜色栈](https://sw.kovidgoyal.net/kitty/color-stack/)。普通终端在支持 `nvim_ui_send` 和 [OSC 11](https://ghostty.org/docs/vt/osc/1x) 时读取底色，用于离开预览、切换主题和正常退出时还原。tmux、screen、Zellij 中不发送改色指令。

## Windows Terminal

在「设置 → 所用配置文件 → 外观」里打开亚克力效果，试用 86% 不透明度。Windows Terminal 自己控制模糊。WindVim 不向 Windows Terminal 发送改色指令，主题与启动背景明暗不匹配时使用实色保证可读性。

- 也可以在现有配置文件里设置 `"useAcrylic": true` 和 `"opacity": 86`。参见 [Microsoft 外观设置](https://learn.microsoft.com/windows/terminal/customize-settings/profile-appearance#transparency)。
- 如果切换到其他应用就变为实色，检查全局设置 `compatibility.enableUnfocusedAcrylic`。参见 [Microsoft 交互设置](https://learn.microsoft.com/windows/terminal/customize-settings/interaction#enable-unfocused-acrylic)。
- 若终端自身连空白命令行都不透明，请先检查终端配置文件及系统透明效果设置。单独更换 Neovim 配色不会让桌面透出来。

## Linux

在当前终端里选择对应的配置即可。下列数值是示例，不需要同时配置多款终端。

**Kitty** 在 `kitty.conf` 中设置以下两项。X11 透明需要合成器。Wayland 的背景模糊需要合成器支持对应扩展，具体算法和强度由平台决定。参见 [Kitty 背景设置](https://sw.kovidgoyal.net/kitty/conf/#opt-kitty.background_opacity)。

```conf
background_opacity 0.86
background_blur 30
```

**Ghostty** 使用 `background-opacity = 0.86` 和 `background-blur = true`。Linux 端的模糊强度由桌面决定。参见 [Ghostty 配置](https://ghostty.org/docs/config/reference#background-blur)。

**Alacritty** 在已有的 `[window]` 表里设置 `opacity = 0.86`。KDE Wayland 可另设 `blur = true`。参见 [Alacritty 窗口选项](https://alacritty.org/config-alacritty.html#window)。

**X11 上已使用 Picom 的桌面** 可以在现有配置里启用原生高斯模糊。不要与已经运行的桌面合成器同时启动。以下示例影响 Picom 管理的透明窗口，若只想作用于终端，请按窗口类限制规则。参见 [Picom 模糊设置](https://github.com/yshui/picom/blob/next/man/picom.1.adoc#blur)。

```conf
blur-background = true;
blur: {
  method = "gaussian";
  size = 18;
  deviation = 7.0;
};
```

## 故障定位

1. 先用普通终端窗口观察后方内容。完全不透时，检查不透明度是否为 100%，X11 上再检查是否有合成器。
2. 若能透出后方内容但边缘依然锐利，说明透明生效，需另查终端和桌面是否支持模糊。WindVim 不会模糊代码或自行处理桌面图像。
3. 若只有编辑区不透明，检查是否选择了「关」、第三方配色，或当前终端底色与主题相反。无法可靠同步时，先让终端和主题采用同一明暗模式。
4. 在浏览器中使用 GoTTY 时，能看到的底层是网页终端。桌面能否透过浏览器窗口由浏览器和系统决定。
