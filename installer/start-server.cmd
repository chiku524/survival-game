@echo off
rem Runs a server with nobody playing on it: no window, just this console.
rem Others join it by this PC's address. Type stop and press Enter to save and end it.
"%~dp0SurvivalGame.console.exe" --headless -- --server %*
