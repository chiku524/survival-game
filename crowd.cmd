@echo off
rem Tries a server with a crowd of stand-in players and says how it coped.
rem   crowd.cmd          100 stand-ins for a minute
rem   crowd.cmd 200      200 of them
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\crowd.ps1" %*
