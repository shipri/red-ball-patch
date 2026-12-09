# Playing the game when Flash is gone

The game is a Flash film. On Windows the only thing that can play **real** Flash
is the ActiveX control that Internet Explorer used to host — and on this machine
Internet Explorer has been removed, not merely disabled: creating its COM object
fails with `REGDB_E_CLASSNOTREG`, which means the class does not exist any more.
No launcher can conjure it back. That is why there are two routes, and why the
second one is the one that will work.

## The short way

Download **`release/red-ball-launcher.zip`** (5.7 MB), extract it, and
double-click:

```
Play Red Ball.cmd            real Flash, if this computer still has a host for it
Play Red Ball.cmd ruffle     Ruffle in Edge -- no Flash at all
```

## Route 1 — `Play Red Ball.cmd`

Starts `mshta.exe`, the Windows HTML Application Host, with `Play Red Ball.hta`.
Same MSHTML engine as IE, same Flash control, no IE process involved. It writes
the `<object>` while the document is still being parsed, gives it explicit
pixels, hands Flash a URL, and then **reports what the control says about
itself**:

```
flash     WIN 11,5,502,149
tag       attached
film      100% loaded, frame 3 of 6, playing yes
movie     file:///C:/red-ball/Red Ball - Tournament Edition.swf
size      566x432 in 566x432
```

Those six lines are the whole diagnosis: whether the control attached, whether
the film loaded, which URL it was given, and how big the tag is. If the report
says the tag is **NOT attached**, the page could not host the control; if it
says *attached* but `0% loaded`, the control will not read that file. If nothing
works it also loads the film **as a page of its own** (the way IE opened a
`.swf` when you double-clicked one), and puts `PLAY WITH RUFFLE (EDGE)` on the
report.

## Route 2 — `Play Red Ball.cmd ruffle`

Runs **Ruffle**, a Flash player written in WebAssembly, in Edge:

* `player/ruffle/ruffle.js` and `ruffle_web_bg.QDRSAAAZ.wasm` — Ruffle 0.8.0,
  the self-hosted web build, vendored so the game works with no network and no
  CDN. MIT OR Apache-2.0, both licences in the folder.
  `tools/fetch_ruffle.py` fetches it again if it ever needs replacing.
* `Play Red Ball (Ruffle).html` — the page. It loads Ruffle, hands it the film,
  and keeps keyboard focus on the player so `F2` and `Ctrl+Alt+D` arrive.
* The `.cmd` starts Edge with `--allow-file-access-from-files` **and a profile
  folder of its own**: a browser will not let a page read files from disk
  otherwise, and a switch is ignored if Edge is already running.

Ruffle is a reimplementation, not Flash: most things work, some timings and
sounds will not match exactly. It is the only route that does not depend on
Adobe's control existing.

## If a downloaded file will not run

Right-click it, **Properties**, tick **Unblock**, OK — Edge marks downloads and
Windows uses that mark to stop HTA, script and batch files.

## What is *not* going to work

Edge, Chrome and Firefox do not run SWF films by themselves: opening the game in
one gives a blank page, a download prompt or a black rectangle. `index.html` is
the web editor page and needs a browser that can play Flash, so on this machine
it is documentation rather than a tool.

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
