@echo off
rem Scripted visual playtest with screenshots in out\autoplay\. Opens a real window.
rem   tools\autoplay.cmd               1920x1080
rem   tools\autoplay.cmd 1280x800      Steam Deck size (any WxH works)
rem   tools\autoplay.cmd places [WxH]  every place, its last night, its dawn, the map
rem   tools\autoplay.cmd flash         measures flashes with the no flash setting off and on
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "WALK=smoke"
set "PACE="
if /i "%~1"=="places" (
    set "WALK=places"
    shift
)
if /i "%~1"=="flash" (
    set "WALK=flash"
    set "PACE=--fixed-fps 60"
    shift
)
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
"%GODOT_BIN%" --path . %PACE% --resolution %SIZE% -- --autoplay=%WALK%
exit /b %ERRORLEVEL%
