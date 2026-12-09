@echo off
rem  Red Ball -- one double-click.
rem
rem  1: Internet Explorer, started through COM.  This is the way the game was
rem     played on this machine before Windows stopped *starting* IE from the
rem     shell: iexplore.exe redirects to Edge, but CreateObject does not, and
rem     this is the same mechanism Edge's own IE mode uses.  IE hosts the Flash
rem     film natively, so nothing has to be embedded by hand.
rem  2: if IE cannot be created at all, mshta.exe -- the Windows HTML
rem     Application Host -- which is the same MSHTML engine and can host the
rem     Flash control itself.
setlocal
cd /d "%~dp0"

set "GAME=%~dp0Red Ball - Tournament Edition.swf"
if exist "%GAME%" goto havegame
set "GAME=%~dp0release\Red Ball - Tournament Edition.swf"
if exist "%GAME%" goto havegame
set "GAME="
for %%F in ("%~dp0*.swf") do if not defined GAME set "GAME=%%~fF"
if not defined GAME for %%F in ("%~dp0release\*.swf") do if not defined GAME set "GAME=%%~fF"

:havegame
if not defined GAME goto nogame

rem ---------------------------------------------------------------- IE via COM
set "PS=powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command"
%PS% "$ErrorActionPreference='Stop'; $f='%GAME%'; if(-not (Test-Path -LiteralPath $f)){exit 2}; $u=([uri](Get-Item -LiteralPath $f).FullName).AbsoluteUri; $ie=New-Object -ComObject InternetExplorer.Application; $ie.Visible=$true; try{$ie.ToolBar=0;$ie.StatusBar=$false;$ie.MenuBar=$false;$ie.Resizable=$true;$ie.Width=578;$ie.Height=480;$ie.Left=80;$ie.Top=40}catch{}; $ie.Navigate2($u); exit 0"
if not errorlevel 1 goto done

rem --------------------------------------------------------------- mshta (HTA)
where mshta.exe >nul 2>nul
if errorlevel 1 goto nobrowser
if not exist "%~dp0Play Red Ball.hta" goto nohta
start "" mshta.exe "%~dp0Play Red Ball.hta"
goto done

:nogame
echo.
echo   The game is not next to this file.
echo.
echo   Put "Red Ball - Tournament Edition.swf" in the same folder as
echo   Play Red Ball.cmd and run it again.
echo.
pause
exit /b 2

:nohta
echo.
echo   Internet Explorer could not be started, and Play Red Ball.hta is
echo   missing, so there is nothing left to try.
echo.
echo   Keep these files together:
echo      Play Red Ball.cmd
echo      Play Red Ball.hta
echo      Red Ball - Tournament Edition.swf
echo.
pause
exit /b 1

:nobrowser
echo.
echo   Internet Explorer could not be started and mshta.exe is not available
echo   on this computer.
echo.
echo   Open "Play Red Ball.hta" by hand, or -- if this machine has no Flash at
echo   all -- a standalone Flash projector or the Ruffle emulator can play the
echo   .swf.
echo.
pause
exit /b 1

:done
endlocal
exit /b 0
