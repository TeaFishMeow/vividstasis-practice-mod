@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Install-VividStasisPracticeMod.ps1" -Mode Uninstall
