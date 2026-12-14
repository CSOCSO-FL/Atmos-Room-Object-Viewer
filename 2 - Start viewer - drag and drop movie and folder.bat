@echo off
cd /d "%~dp0"
title Start viewer
echo Atmos Room Object Viewer - Start viewer
echo If asked, select Run
echo ^(To stop being asked next time: untick "Always ask before opening this file" in that box, then press Run.^)
echo.
if "%~1"=="" (
  echo Drag the movie file AND its Atmos data folder onto this file.
  pause
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Start-Viewer.ps1" %*
pause
