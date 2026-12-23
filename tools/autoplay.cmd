@echo off
rem Scripted visual playtest with screenshots in out\autoplay\. Opens a real window.
rem   tools\autoplay.cmd               1920x1080
rem   tools\autoplay.cmd 1280x800      Steam Deck size (any WxH works)
rem   tools\autoplay.cmd places [WxH]  every place, its last night, its dawn, the map
rem   tools\autoplay.cmd late [WxH]    the same from the lighthouse to the end of the road
rem   tools\autoplay.cmd first [WxH]   a new player from an empty save to the second place
rem   tools\autoplay.cmd places 1280x800 sk   the last argument is the language
rem   tools\autoplay.cmd crowd [WxH]   the thickest moment of every place, always the same
rem   tools\autoplay.cmd end [WxH]     the Night Itself frame by frame, the end, the credits
rem   tools\autoplay.cmd look [WxH]    every place, boss, dawn, post and screen at fixed moments
rem   tools\autoplay.cmd through       every night of places 3 to 7 to its end, about ten minutes
rem   tools\autoplay.cmd still         films a heavy night and a boss fight, the picture must stand still
rem   tools\autoplay.cmd flash         measures flashes with the no flash setting off and on
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "WALK=smoke"
set "PACE="
for %%W in (places late first crowd end look still flash through) do if /i "%~1"=="%%W" set "WALK=%%W"
if "%WALK%"=="flash" set "PACE=--fixed-fps 60"
if "%WALK%"=="through" set "PACE=--fixed-fps 60"
if "%WALK%"=="still" set "PACE=--fixed-fps 60"
if "%WALK%"=="crowd" set "PACE=--fixed-fps 60"
if "%WALK%"=="look" set "PACE=--fixed-fps 60"
if not "%WALK%"=="smoke" shift
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "SPEECH=%~2"
if "%SPEECH%"=="" set "SPEECH=en"
"%GODOT_BIN%" --path . %PACE% --resolution %SIZE% -- --autoplay=%WALK% --lang=%SPEECH%
exit /b %ERRORLEVEL%
