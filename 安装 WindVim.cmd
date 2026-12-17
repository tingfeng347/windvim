@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
echo 欢迎安装 WindVim
echo 如果提示安装 PowerShell，请按 Y 同意或按 N 取消。
pushd "%~dp0" || exit /b 1
if not exist ".\install.cmd" (
    echo 请先将整个 ZIP 压缩包解压到文件夹，再双击安装。
    pause
    popd
    exit /b 1
)
call ".\install.cmd"
set "result=%errorlevel%"
popd
if not "%result%"=="0" goto stopped
echo 安装完成！打开新的终端，输入 windvim 并按回车即可启动。
echo 第一次启动需要联网下载插件，请等待中文首页加载完成。
goto finish
:stopped
echo 安装未完成。请查看上面的提示，解决问题后可以再次双击安装。
:finish
pause
exit /b %result%
