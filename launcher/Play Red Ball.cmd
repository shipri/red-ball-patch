@echo off
rem Opens the game in a window that still has the Flash control in it.
rem Double-click this file. You can also drag the .swf onto it.
setlocal
cd /d "%~dp0"

set "HTA=%~dp0Play Red Ball.hta"
if not exist "%HTA%" goto nohta

where mshta.exe >nul 2>nul
if errorlevel 1 goto nohta

if "%~1"=="" (
   start "" mshta.exe "%HTA%"
) else (
   start "" mshta.exe "%HTA%" "%~f1"
)
exit /b 0

:nohta
echo.
echo   Could not start the game window.
echo.
echo   "Play Red Ball.hta" was not found next to this file, or
echo   mshta.exe (the Windows HTML Application Host) is not available.
echo.
echo   Keep these three files in one folder and try again:
echo      Play Red Ball.cmd
echo      Play Red Ball.hta
echo      Red Ball - Tournament Edition.swf
echo.
echo   If your computer will not run .hta files, double-click
echo   "Open in real IE.vbs" instead.
echo.
pause
exit /b 1
