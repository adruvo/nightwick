@echo off
rem Performance bench of a night with N nightmares (default 3000). Prints frame times.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "COUNT=%~1"
if "%COUNT%"=="" set "COUNT=3000"
"%GODOT_BIN%" --path . -- --bench=%COUNT%
exit /b %ERRORLEVEL%
