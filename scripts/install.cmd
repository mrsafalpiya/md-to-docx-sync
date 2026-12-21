@echo off
rem Wrapper so install.ps1 runs even when the PowerShell execution policy blocks scripts.
rem Accepts the same arguments, e.g.: scripts\install.cmd -Uninstall
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
exit /b %ERRORLEVEL%
