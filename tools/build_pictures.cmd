@echo off
rem Paints the signs and landmarks (tools\pictures.gdshader, tools\landmarks.gdshader) into assets\pictures. Opens a window for a moment.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 320x320 -s res://tools/build_pictures.gd
exit /b %ERRORLEVEL%
