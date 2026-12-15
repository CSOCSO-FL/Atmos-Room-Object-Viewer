@echo off
setlocal
cd /d "%~dp0"
title Make Atmos files
echo Atmos Room Object Viewer - Make Atmos files
echo If asked, select Run
echo ^(To stop being asked next time: untick "Always ask before opening this file" in that box, then press Run.^)
echo.
if "%~1"=="" (
  echo Drag a movie file onto this file.
  pause
  exit /b
)
set "TOOLS=%~dp0tools\"
if not exist "%TOOLS%ffmpeg.exe" ( echo ffmpeg.exe is not in the tools folder. & pause & exit /b )
if not exist "%TOOLS%truehdd.exe" ( echo truehdd.exe is not in the tools folder. & pause & exit /b )
set "ATTR="
for %%A in ("%~1") do set "ATTR=%%~aA"
set "IN="
set "HOWTO=drag the movie file AND the new data folder onto "2 - Start viewer"."
if "%ATTR:~0,1%"=="d" goto :isfolder
rem a single movie file: its data goes into a new folder next to it
set "IN=%~f1"
set "FILEMODE=1"
for %%F in ("%IN%") do set "DESTBASE=%%~dpF"
goto :gotmovie
:isfolder
rem a folder: the movie inside it is used, and the data stays in that folder
set "DIR=%~f1"
set "NMOV=0"
for %%E in (mkv mp4 m2ts mov m4v avi) do for %%F in ("%DIR%\*.%%E") do call :countmovie "%%~fF"
if %NMOV% gtr 1 (
  echo This folder has %NMOV% movies. Please drag just one movie file instead.
  pause
  exit /b
)
if not defined IN (
  echo There is no movie file in that folder.
  pause
  exit /b
)
set "DEST=%DIR%\"
set "HOWTO=drag the movie folder onto "2 - Start viewer"."
:gotmovie
for %%F in ("%IN%") do set "NAME=%%~nF"
rem Windows cannot handle file paths longer than about 260 characters, so the data folder gets a shortened name
rem and its files get short names too (the folder name still tells which movie they belong to).
set "FM=%NAME%.atmos.metadata"
set "FL=%NAME%.levels.txt"
set "FS=%NAME%.start.txt"
set "FW=%NAME%.objects.wav"
set "FWT=%NAME%.objects.txt"
if defined FILEMODE set "SHORT=%NAME:~0,50%"
if defined FILEMODE set "DEST=%DESTBASE%%SHORT% - Atmos data\"
if defined FILEMODE set "FM=atmos.metadata"
if defined FILEMODE set "FL=levels.txt"
if defined FILEMODE set "FS=start.txt"
if defined FILEMODE set "FW=objects.wav"
if defined FILEMODE set "FWT=objects.txt"
if not exist "%DEST%" mkdir "%DEST%"
echo.
echo Movie found: %NAME%
echo.
echo Audio tracks in this movie:
set "INFO=%TEMP%\atmos_tracks.txt"
"%TOOLS%ffmpeg.exe" -hide_banner -i "%IN%" 2>"%INFO%"
set "TN=0"
set "DEF="
set "DEF2="
for /f "usebackq delims=" %%L in (`findstr /C:"Audio:" "%INFO%"`) do call :showtrack "%%L"
del "%INFO%" >nul 2>&1
if not defined DEF set "DEF=%DEF2%"
if not defined DEF set "DEF=0"
echo.
echo The Atmos track looks like track %DEF%. Just press Enter to use it.
set "TRK=%DEF%"
set /p TRK=Which track number? [Enter = %DEF%]: 
set "START="
set /p START=Start at: type 0 for the beginning, or an exact time like 0:45:00: 
set "LEN=all"
set /p LEN=How long: type all for the whole movie, or the number of minutes from the start point: 
set "WANTWAV=n"
set /p WANTWAV=Also save just the objects as ONE WAV file? Type y for yes or n for no [Enter = n]: 
if defined WANTWAV set "WANTWAV=%WANTWAV:~0,1%"
set "SS="
if defined START ( echo %START%| findstr /R "^[0-9][0-9:.]*$" >nul && set "SS=-ss %START%" )
if defined START if not defined SS echo ^(Start time not understood, starting at the beginning.^)
set "TT="
if /i not "%LEN%"=="all" ( echo %LEN%| findstr /R "^[0-9][0-9]*$" >nul || set "LEN=all" )
if /i not "%LEN%"=="all" ( set /a SEC=%LEN%*60 & call set "TT=-t %%SEC%%" )
set "OUT=%~dp0work\job"
if exist "%OUT%" rmdir /s /q "%OUT%"
mkdir "%OUT%"
echo.
echo Step 1 of 3: copying the audio track out of the movie...
rem Cutting from the middle of a movie starts at the closest picture keyframe, which can be a second or more
rem before the time you typed. So first find out the exact time where the copied audio really begins.
set "ASTART="
"%TOOLS%ffmpeg.exe" -y -hide_banner -loglevel fatal %SS% -i "%IN%" -map 0:a:%TRK% -c copy -copyts -frames:a 3 "%OUT%\probe.mka"
if exist "%OUT%\probe.mka" "%TOOLS%ffmpeg.exe" -hide_banner -i "%OUT%\probe.mka" 2>"%OUT%\probe.txt"
if exist "%OUT%\probe.txt" for /f "tokens=2 delims=," %%a in ('findstr /C:"Duration" "%OUT%\probe.txt"') do for /f "tokens=2" %%b in ("%%a") do set "ASTART=%%b"
if defined ASTART ( echo %ASTART%| findstr /R "^[0-9][0-9.]*$" >nul || set "ASTART=" )
"%TOOLS%ffmpeg.exe" -y -hide_banner -loglevel fatal -stats %SS% -i "%IN%" %TT% -map 0:a:%TRK% -c copy "%OUT%\x.thd"
echo.
if not exist "%OUT%\x.thd" (
  echo Could not copy that audio track. Try another track number.
  pause
  exit /b
)
echo Step 2 of 3: reading the Atmos objects ^(this takes a minute^)...
"%TOOLS%truehdd.exe" decode "%OUT%\x.thd" --output-path "%OUT%\x"
if not exist "%OUT%\x.atmos.metadata" (
  echo.
  echo No Atmos data was found. Try another audio track number.
  pause
  exit /b
)
set "STARTSAVE=0:00"
if defined SS set "STARTSAVE=%START%"
if defined ASTART set "STARTSAVE=%ASTART%"
>"%OUT%\x.start.txt" echo %STARTSAVE%
echo.
echo Step 3 of 3: measuring how loud every object is ^(this can take a few minutes for a whole movie^)...
pushd "%OUT%"
"%TOOLS%ffmpeg.exe" -y -hide_banner -loglevel fatal -stats -i "x.atmos.audio" -af "asetnsamples=n=4800:p=0,astats=metadata=1:reset=1:measure_overall=none:measure_perchannel=RMS_level,ametadata=mode=print:file=levels.txt" -f null -
popd
echo.
if /i "%WANTWAV%"=="y" call :makewav
if exist "%OUT%\levels.txt" move /y "%OUT%\levels.txt" "%DEST%%FL%" >nul
rem the big temporary files are not needed any more (this also frees the metadata file)
del /q "%OUT%\x.atmos.audio" "%OUT%\x.thd" "%OUT%\x.atmos" "%OUT%\probe.mka" "%OUT%\probe.txt" >nul 2>&1
move /y "%OUT%\x.atmos.metadata" "%DEST%%FM%" >nul
move /y "%OUT%\x.start.txt" "%DEST%%FS%" >nul
rem only clean up the work folder when everything really arrived
if exist "%DEST%%FM%" if exist "%DEST%%FS%" goto :allmoved
echo.
echo Something went wrong while saving the files into:
echo    %DEST%
echo Your files were NOT deleted. They are still in:
echo    %OUT%
pause
exit /b
:allmoved
rmdir /s /q "%OUT%" >nul 2>&1
echo Done. These small files were put in:
echo    %DEST%
echo    %FM%
echo    %FL%
echo    %FS%
if exist "%DEST%%FW%" echo    %FW%   ^(only the objects, one channel each; %FWT% says which object is which channel^)
echo From now on, %HOWTO%
pause
exit /b

:makewav
echo Extra step: saving just the objects as one WAV file ^(this can take a few minutes, and the file can be large^)...
set "NOBJ=0"
set "NBED=0"
for /f %%a in ('findstr /R /C:"^      - ID: " "%OUT%\x.atmos" ^| find /c /v ""') do set "NOBJ=%%a"
for /f %%a in ('findstr /R /C:"^ *- channel: " "%OUT%\x.atmos" ^| find /c /v ""') do set "NBED=%%a"
if "%NOBJ%"=="0" (
  echo No separate objects were found, so no WAV file was made.
  goto :eof
)
rem the bed channels come first in the audio file, then the objects, one channel each
set "PAN=pan=%NOBJ%C"
set /a I=0
:panloop
set /a SRC=NBED+I
set "PAN=%PAN%|c%I%=c%SRC%"
set /a I+=1
if %I% lss %NOBJ% goto :panloop
"%TOOLS%ffmpeg.exe" -y -hide_banner -loglevel fatal -stats -i "%OUT%\x.atmos.audio" -af "%PAN%" -c:a pcm_s24le -rf64 auto "%OUT%\objects.wav"
if not exist "%OUT%\objects.wav" (
  echo Could not make the WAV file. The other files are not affected.
  goto :eof
)
>"%OUT%\objects.txt" echo The channels in objects.wav are in this order, first line = channel 1:
findstr /R /C:"^      - ID: " "%OUT%\x.atmos" >>"%OUT%\objects.txt"
move /y "%OUT%\objects.wav" "%DEST%%FW%" >nul
move /y "%OUT%\objects.txt" "%DEST%%FWT%" >nul
echo Objects WAV saved.
goto :eof

:showtrack
set "LN=%~1"
set "LN=%LN:*Audio: =%"
set "NOA=%LN:Atmos=%"
set "NOT=%LN:truehd=%"
set "MARK="
if not "%NOA%"=="%LN%" set "MARK=   [Atmos]"
if not "%NOA%"=="%LN%" if not defined DEF set "DEF=%TN%"
if not "%NOT%"=="%LN%" if not defined DEF2 set "DEF2=%TN%"
echo   Track %TN%:  %LN%%MARK%
set /a TN+=1
goto :eof

:countmovie
set /a NMOV+=1
if not defined IN set "IN=%~1"
goto :eof
