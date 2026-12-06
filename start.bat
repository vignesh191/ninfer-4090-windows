@echo off
setlocal
rem start.bat [qwen4^|27b] [preset]   -  serve a model on http://127.0.0.1:8080/v1 (details: README.md)
rem Windows PowerShell builds its own module path; one inherited from PowerShell 7 would break it.
set "PSModulePath="
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start.ps1" %*
if errorlevel 1 if "%~1"=="" pause
