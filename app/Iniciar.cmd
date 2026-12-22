@echo off
chcp 65001 >nul
title Terminal Studio
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1" %*
