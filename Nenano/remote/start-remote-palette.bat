@echo off
rem Nenano - the remote palette (1.0, build 0.1.3.cla). Keep this window open while you use it.
title Nenano - remote palette
cd /d "%~dp0"
where py >nul 2>nul
if %errorlevel%==0 (
  py -3 byz-remote.py
  goto end
)
where python >nul 2>nul
if %errorlevel%==0 (
  python byz-remote.py
  goto end
)
echo Python 3 is not installed. Install it from https://www.python.org/downloads/
echo (tick "Add python.exe to PATH"), then start this again.
:end
pause
