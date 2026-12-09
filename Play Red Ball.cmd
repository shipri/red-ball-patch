@echo off
rem  Red Ball -- one double-click.
rem
rem  The film is Flash, and on Windows the only thing that can play real Flash
rem  is the ActiveX control: Internet Explorer used to host it, and IE is gone
rem  from this computer (its COM class is unregistered).  So:
rem
rem     no arguments   -> mshta.exe, the Windows HTML Application Host.  Same
rem                       MSHTML engine, same control, no IE process.  Its
rem                       window reports what the control says about itself,
rem                       and can hand over to the emulator below.
rem     ruffle         -> Ruffle in Edge: no Flash at all, works without it.
rem
rem  The patched build in release\ is preferred over the original .swf in the
rem  root of this folder -- that one is the unmodified game.
setlocal
cd /d "%~dp0"

if /i "%~1"=="ruffle" goto ruffle

set "GAME=%~dp0release\Red Ball - Tournament Edition.swf"
if exist "%GAME%" goto havegame
set "GAME=%~dp0Red Ball - Tournament Edition.swf"
if exist "%GAME%" goto havegame
set "GAME="
for %%F in ("%~dp0release\*.swf") do if not defined GAME set "GAME=%%~fF"
if not defined GAME for %%F in ("%~dp0*.swf") do if not defined GAME set "GAME=%%~fF"

:havegame
if not defined GAME goto nogame

where mshta.exe >nul 2>nul
if errorlevel 1 goto ruffle
if not exist "%~dp0Play Red Ball.hta" goto ruffle

start "" mshta.exe "%~dp0Play Red Ball.hta"
endlocal
exit /b 0

rem ------------------------------------------------------------------ ruffle
:ruffle
set "PAGE=%~dp0Play Red Ball (Ruffle).html"
if not exist "%PAGE%" goto nopage
set "EDGE=%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
if exist "%EDGE%" goto haveedge
set "EDGE=%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"
if exist "%EDGE%" goto haveedge
set "EDGE=%LOCALAPPDATA%\Microsoft\Edge\Application\msedge.exe"
if exist "%EDGE%" goto haveedge
start "" "%PAGE%"
endlocal
exit /b 0

:haveedge
rem  A page on file:// may not read other files unless the browser is started
rem  with this switch, and a switch does nothing if Edge is already running --
rem  hence the separate profile folder.
start "" "%EDGE%" --user-data-dir="%LOCALAPPDATA%\RedBallEdge" --allow-file-access-from-files --no-first-run --no-default-browser-check "%PAGE%"
endlocal
exit /b 0

:nogame
echo.
echo   The game is not in this folder.
echo.
echo   Put "Red Ball - Tournament Edition.swf" here, or in a "release" folder
echo   beside this file, and run it again.
echo.
pause
exit /b 2

:nopage
echo.
echo   "Play Red Ball (Ruffle).html" is missing, so there is nothing to open.
echo.
echo   Keep these together:
echo      Play Red Ball.cmd
echo      Play Red Ball.hta
echo      Play Red Ball (Ruffle).html
echo      player\ruffle\  (ruffle.js and the .wasm file)
echo.
pause
exit /b 1
