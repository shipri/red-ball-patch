# Playing the game when Windows will not run Internet Explorer

The game is a Flash film, and on Windows Flash exists as the **ActiveX control**
Internet Explorer used to load. When Windows says *"IE11 is not supported"* it
has not removed that control — it has stopped you **starting IE**. Double-clicking
the `.swf` now hands it to Edge, Edge has no Flash, and an empty page with no
loading bar is what that looks like. The game file is fine.

## The short way

Download **`release/red-ball-launcher.zip`**, extract it, double-click
**`Play Red Ball.cmd`**. That is everything: the game, the launcher, the page.

## What the pieces are

| File | What it does |
| --- | --- |
| `Play Red Ball.cmd` | Starts **Internet Explorer through COM** -- `CreateObject("InternetExplorer.Application")`, which Windows still allows even though double-clicking `iexplore.exe` hands you Edge. IE hosts the film natively, so nothing has to be embedded by hand. If IE cannot be created at all, it falls back to `Play Red Ball.hta`. You can also drag a `.swf` onto it. |
| `Play Red Ball.hta` | The fallback window: `mshta.exe`, the Windows HTML Application Host. Same MSHTML engine, same Flash control, no IE process. It writes the `<object>` into the document while it is still being parsed, gives it explicit pixels and hands Flash a URL; after 2.5 s it says whether **the page could not host the control** or **the control would not play this file**, names the URL it used, and offers to open the film directly. |
| `index.html` | The web editor page. It needs a browser with Flash, so on a machine with no such browser it is documentation rather than a tool. |

Keys: **F2** or **Ctrl+E** opens the level editor from the menu, **Ctrl+Alt+D**
shows the diary.

## If the window opens dark and empty

The message in the window now says what the Flash control was handed. In order
of likelihood:

1. **Which window is it?** The first route (IE) and the second (mshta) look
   different: IE has its own frame and an address bar you hid, mshta has ours.
   The message text is the same question either way, and it now distinguishes
   "the page could not host the control" from "the control would not play the
   file", with the URL in it — that is the thing to send on.
2. **A path the old player cannot read.** Flash Player 11.5 is what runs here.
   Move the whole folder to `C:\redball` and try again; that removes spaces,
   long paths and unusual characters from the question.
3. **Windows blocked the download.** Right-click `Play Red Ball.cmd`,
   **Properties**, tick **Unblock**, OK. Edge adds that mark to downloads;
   Firefox and Chrome do not.
4. **No Flash control at all.** The window says so in a sentence, and no
   swearing at the game will help. A standalone Flash projector or the Ruffle
   emulator can still open the `.swf`.

## What is *not* going to work

Edge, Chrome and Firefox do not run SWF films: opening the game in one of them
gives a blank page, a download prompt or a black rectangle, and no diary.

## Why this is in the repository at all

"the game does not start" and "the film is broken" are different failures and
only one of them is the game's. A launcher that shows the loading bar and the
menu proves the file is fine and the host was at fault; a launcher that shows a
dark window prints *which* control problem it hit. The diary (`Ctrl+Alt+D`) is
the same test from inside the film.
