@echo off
rem Launches the game. Double-click this file, or run it from a terminal.
rem Add --editor to open the project in the Godot editor instead.
setlocal

where godot >nul 2>nul
if not errorlevel 1 (
    godot --path "%~dp0." %*
    exit /b
)

rem winget installs Godot under a versioned file name, so look for it there.
set "GODOT="
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do (
    for %%F in ("%%D\Godot_v*_win64.exe") do set "GODOT=%%F"
)

if not defined GODOT (
    echo Godot was not found. Install it with: winget install GodotEngine.GodotEngine
    pause
    exit /b 1
)

"%GODOT%" --path "%~dp0." %*
