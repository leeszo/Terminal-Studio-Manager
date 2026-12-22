@echo off
chcp 65001 >nul
title Terminal Studio - Instalar
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\desktop\Instalar.ps1" %*
if errorlevel 1 pause
