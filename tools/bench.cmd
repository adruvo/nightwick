@echo off
rem Performance bench of a night with N nightmares (default 3000). Prints frame times.
rem   tools\bench.cmd 3000 fen lite    in a place, with the cheap light of phones
rem   tools\bench.cmd 3000 fen lite packs   and thinned like on a phone; easy = an early night
rem   tools\bench.cmd 3000 ice no-horde  without a layer: no-ground, no-horde, no-air
rem   tools\bench.cmd 3000 hill boss    with the last boss of the place lying bare
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "COUNT=%~1"
if "%COUNT%"=="" set "COUNT=3000"
if not "%~2"=="" set "COUNT=%COUNT%,%~2"
if not "%~3"=="" set "COUNT=%COUNT%,%~3"
if not "%~4"=="" set "COUNT=%COUNT%,%~4"
"%GODOT_BIN%" --path . -- --bench=%COUNT%
exit /b %ERRORLEVEL%
