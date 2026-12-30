@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Install-VividStasisPracticeMod.ps1" -Mode Uninstall
if errorlevel 1 (
  echo The installer could not start or complete. See the message above.
  pause
  exit /b 1
)
