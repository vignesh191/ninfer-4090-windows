@echo off
setlocal
rem download.bat [qwen4^|27b]   -  download a model into models\ and verify it (details: README.md)
rem Windows PowerShell builds its own module path; one inherited from PowerShell 7 would break it.
set "PSModulePath="
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\download.ps1" %*
if "%~1"=="" pause
