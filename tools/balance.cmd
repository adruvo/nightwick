@echo off
rem Balance table without a window: one build plays the whole journey.
rem   tools\balance.cmd flame 4       oath (flame, march, ash) and number of seeds
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/balance.gd -- %*
exit /b %ERRORLEVEL%
