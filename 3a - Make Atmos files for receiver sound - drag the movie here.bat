@echo off
setlocal
cd /d "%~dp0"
title Make Atmos files for receiver sound
echo Atmos Room Object Viewer - Make Atmos files for receiver sound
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
set "HOWTO=drag the movie file AND the new data folder onto "3b - Watch with receiver sound in mpv"."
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
set "HOWTO=drag the movie folder onto "3b - Watch with receiver sound in mpv"."
:gotmovie
for %%F in ("%IN%") do set "NAME=%%~nF"
rem Windows cannot handle file paths longer than about 260 characters, so the data folder gets a shortened name
rem and its files get short names too (the folder name still tells which movie they belong to).
set "FM=%NAME%.atmos.metadata"
set "FL=%NAME%.levels.txt"
set "FS=%NAME%.start.txt"
set "FF=%NAME%.audio.wav"
set "FFT=%NAME%.audio.txt"
if defined FILEMODE set "SHORT=%NAME:~0,50%"
if defined FILEMODE set "DEST=%DESTBASE%%SHORT% - Atmos data\"
if defined FILEMODE set "FM=atmos.metadata"
if defined FILEMODE set "FL=levels.txt"
if defined FILEMODE set "FS=start.txt"
if defined FILEMODE set "FF=audio.wav"
if defined FILEMODE set "FFT=audio.txt"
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
set "WANTAUDIO=y"
set /p WANTAUDIO=Save the audio for receiver sound ^(the Atmos Object Player^)? It is a big file. Type y for yes or n for no [Enter = y]: 
if defined WANTAUDIO set "WANTAUDIO=%WANTAUDIO:~0,1%"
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
if /i "%WANTAUDIO%"=="y" call :makeaudio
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
if exist "%DEST%%FF%" echo    %FF%   ^(the audio for the Atmos Object Player; %FFT% lists the channels^)
echo From now on, %HOWTO%
pause
exit /b

:makeaudio
echo Extra step: saving the audio for playback ^(this can take a few minutes, and the file can be large^)...
"%TOOLS%ffmpeg.exe" -y -hide_banner -loglevel fatal -stats -i "%OUT%\x.atmos.audio" -c:a pcm_s24le -rf64 auto "%OUT%\audio.wav"
if not exist "%OUT%\audio.wav" (
  echo Could not make the audio file. The other files are not affected.
  goto :eof
)
>"%OUT%\audio.txt" echo The channels in audio.wav are in this order, first line = channel 1. The fixed channels come first, then the objects:
findstr /R /C:"^ *- channel: " "%OUT%\x.atmos" >>"%OUT%\audio.txt"
findstr /R /C:"^      - ID: " "%OUT%\x.atmos" >>"%OUT%\audio.txt"
move /y "%OUT%\audio.wav" "%DEST%%FF%" >nul
move /y "%OUT%\audio.txt" "%DEST%%FFT%" >nul
echo Audio for playback saved.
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
