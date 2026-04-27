@echo off
set TARGET=%~1
set TIMEOUT=%~2
if "%TARGET%"=="" set TARGET=.
if "%TIMEOUT%"=="" set TIMEOUT=120
powershell -ExecutionPolicy Bypass -File "%~dp0scripts\flutter_analyze_safe.ps1" -Target "%TARGET%" -TimeoutSec %TIMEOUT%
