@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0_aplicar.ps1" -Restaurar
echo.
pause
