@echo off
rem Runs a server with nobody playing on it: no window, just this console.
rem Others join it by this PC's address. Type stop and press Enter to save and end it.
setlocal

where godot >nul 2>nul
if not errorlevel 1 (
    godot --headless --path "%~dp0." -- --server %*
    exit /b
)

rem winget installs Godot under a versioned file name, so look for it there.
set "GODOT="
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do (
    for %%F in ("%%D\Godot_v*_win64_console.exe") do set "GODOT=%%F"
)

if not defined GODOT (
    echo Godot was not found. Install it with: winget install GodotEngine.GodotEngine
    pause
    exit /b 1
)

"%GODOT%" --headless --path "%~dp0." -- --server %*
