@echo off
rem Runs setup.ps1 without changing any PowerShell settings, so double-clicking this file works.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
pause
