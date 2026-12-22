@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\_aplicar.ps1" -Tema "Synthwave84"
echo.
pause
