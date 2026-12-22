@echo off
rem Fingerprints of fixed nights after every tick, to prove that faster rules are the same rules.
rem   tools\golden.cmd DIR              write them (first on the old build, with full paths)
rem   tools\golden.cmd DIR OTHER        write them and compare with those in OTHER
rem   tools\golden.cmd DIR OTHER quick  only the thick nights, a minute or two
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/golden.gd -- %*
exit /b %ERRORLEVEL%
