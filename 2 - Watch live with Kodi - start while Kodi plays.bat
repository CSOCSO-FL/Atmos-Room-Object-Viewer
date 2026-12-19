@echo off
cd /d "%~dp0"
title Watch live with Kodi
echo Atmos Room Object Viewer - Watch live with Kodi
echo Start the movie in Kodi ^(on this PC or on a Shield^), then start this file.
echo If asked, select Run
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Start-Viewer-Kodi.ps1" %*
pause
