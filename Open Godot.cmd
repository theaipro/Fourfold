@echo off
setlocal
cd /d "%~dp0"
set "editor=.tools\godot\Godot_v4.8-stable_win64.exe"
if not exist "%editor%" (
    echo Open project.godot with Godot 4.8 or see README.md for setup.
    pause
    exit /b 1
)
start "" "%editor%" --editor --path .
