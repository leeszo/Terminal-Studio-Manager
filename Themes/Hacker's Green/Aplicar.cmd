@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_aplicar.ps1" -Tema "Hacker's Green"
echo.
pause
