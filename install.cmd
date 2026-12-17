@echo off
setlocal EnableExtensions DisableDelayedExpansion
call :findPwsh
if defined WINDVIM_PWSH goto install

echo WindVim requires PowerShell 7 or later. Windows PowerShell 5.1 cannot run WindVim.
for %%I in (winget.exe) do set "WINDVIM_WINGET=%%~$PATH:I"
if not defined WINDVIM_WINGET goto manual
echo WinGet will install Microsoft.PowerShell alongside Windows PowerShell 5.1.
"%SystemRoot%\System32\choice.exe" /C YN /M "Install the latest stable PowerShell now?"
if not "%errorlevel%"=="1" goto cancel
"%WINDVIM_WINGET%" install --id Microsoft.PowerShell --exact --source winget
if not "%errorlevel%"=="0" goto manual
call :findPwsh
if not defined WINDVIM_PWSH goto manual

:install
"%WINDVIM_PWSH%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
exit /b %errorlevel%

:findPwsh
for %%I in (pwsh.exe) do set "WINDVIM_PWSH=%%~$PATH:I"
if defined WINDVIM_PWSH call :checkVersion
if defined WINDVIM_PWSH exit /b 0
set "WINDVIM_PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not exist "%WINDVIM_PWSH%" set "WINDVIM_PWSH="
if defined WINDVIM_PWSH call :checkVersion
if defined WINDVIM_PWSH set "PATH=%ProgramFiles%\PowerShell\7;%PATH%"
exit /b 0

:checkVersion
"%WINDVIM_PWSH%" -NoLogo -NoProfile -NonInteractive -Command "if ($PSVersionTable.PSVersion.Major -lt 7) { exit 1 }" >nul 2>&1
if not "%errorlevel%"=="0" set "WINDVIM_PWSH="
exit /b 0

:cancel
echo Installation cancelled. No changes made.
exit /b 1

:manual
echo PowerShell 7+ is unavailable. See https://aka.ms/install-powershell
echo Open a new terminal after installation and run install.cmd again.
exit /b 1
