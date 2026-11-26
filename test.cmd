@echo off
rem Runs every self-test and says pass or fail for each. Takes about three minutes.
rem Name tests to run only those:  test.cmd items,war
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\test.ps1" %*
