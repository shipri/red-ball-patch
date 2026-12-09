# Playing the game when Windows will not run Internet Explorer

The game is a Flash film, and Flash only exists on a Windows computer as the
**ActiveX control** that Internet Explorer used to load. When Windows 11 says
*"IE11 is not supported"*, it has not removed that control -- it has stopped you
from **starting IE**. Double-clicking the `.swf` now lands in Edge, Edge has no
Flash, and an empty white window with no loading bar is exactly what that looks
like. Nothing is wrong with the game file.

Two ways in, both in this folder. Keep the launcher and the game in **one
folder**:

```
Play Red Ball.cmd
Play Red Ball.hta
Open in real IE.vbs
Red Ball - Tournament Edition.swf
```

## 1. `Play Red Ball.cmd` -- use this first

Double-click it. It starts `mshta.exe`, the Windows HTML Application Host,
which is the same MSHTML engine as IE and can load the same Flash control
**without starting Internet Explorer at all** -- so nothing has to be
"supported" or reinstated. The window is the game, scaled to fit; resize it
and the film scales with it (`showAll`).

* `F2` or `Ctrl+E` opens the level editor from the menu.
* `Ctrl+Alt+D` shows the diary.
* You can also drag the `.swf` onto `Play Red Ball.cmd`.

If Windows shows *"mshta.exe is not recognized"* or your machine blocks
`.hta`, use the second route.

## 2. `Open in real IE.vbs` -- the IE that still works

Double-click it. It creates the Internet Explorer **process through COM**
(`CreateObject("InternetExplorer.Application")`), which Windows still allows --
this is the mechanism Edge's IE mode and every legacy program use -- and points
it at the `.swf` in this folder. If your policy blocks VBScript, this will not
run; the `.cmd` above does not care.

## If a file will not run at all

Files downloaded from the internet carry a mark that can make Windows refuse
HTA and script files. Right-click the file, **Properties**, then tick
**Unblock** at the bottom, and try again. Firefox and Chrome do not add that
mark; Edge does.

## What is *not* going to work

* Edge, Chrome and Firefox do not run SWF films. Opening the game in them gives
  a blank page, a download prompt or a black rectangle, and no diary.
* `flashplayer_32_sa.exe` (the standalone Flash projector) runs the film
  directly if you still have it, and the *Ruffle* emulator can run it if Flash
  is gone from the machine entirely -- both are outside this repository.

## Why this is in the repository at all

Because "the game does not start" and "the film is broken" are different
failures and only one of them is the game's. If a launcher here shows the
loading bar and the menu, the file is fine and the player is the thing that
needs fixing; if the launcher shows the same blank window, the film is what to
look at. The diary (`Ctrl+Alt+D`) is the same test from inside.
