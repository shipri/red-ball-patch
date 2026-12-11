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
Same MSHTML engine as IE, same Flash control, no IE process involved.

The window opens **maximised** and gives the film the whole window. It hosts the
film **as a document of its own** — the way IE played a `.swf` when you
double-clicked one — because that is the route that works here: the `<object>`
tag, which is the obvious way to embed a control, does **not** attach in an HTML
Application on this machine. A report bar shows the Flash version, the file and
the route for four seconds and then steps aside (`report`, top-left, brings it
back); its buttons reload the film, switch between a maximised and a small
window, and hand over to Ruffle.

**Fitting the window.** The film is given `?scale=showall` by default: it scales
to the window in **both** directions, keeps its 550×400 shape, and never
distorts — the spare edge is black, which is the honest way to show a 1.375:1
picture in a wider window. `FILL / FIT` in the report bar switches it to `exact`,
which stretches to every edge and distorts a window of a different shape. The
film reads this from `loaderInfo.parameters.scale` and the diary records which
one it used (`scale: show all`).

`REGDB_E_CLASSNOTREG` from `New-Object -ComObject InternetExplorer.Application`
is worth keeping in mind while reading all this: it means the *class* is not
registered, so IE is absent rather than switched off, and no shell trick can
bring it back. MSHTML and the Flash control are separate things and both survive
— which is why this route works at all.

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

## The ten "script on this page" dialogs

`An error has occurred in the script on this page ... Unable to set property
'rbReady' of undefined or null reference`, one dialog per name — `rbInfo`,
`rbBlocks`, `rbCode`, `rbParse`, `rbPlay`, `rbRemote` and the rest. Those are
the bridge's callback names, and the cause is that **`ExternalInterface.available`
is not the same question as "is there a page"**. A film hosted as a document of
its own reports the bridge as available and has nothing behind it, so every
`addCallback` throws inside the host and the player has to dismiss a dialog for a
bridge nobody asked for.

A page now opts in with `flashvars="bridge=1"`, which `index.html` sets. The
launcher does not, so the game installs no callbacks, makes no calls into the
page, and writes one line to the diary instead: `bridge: no page asked`. The
LocalConnection listener stays, because that is how a standalone copy is handed
levels.

## `Error #1006`, and why the levels list was empty

`#1006` is *a call on something that is not a function*. `Records.bestOf` had

```actionscript
var best:int = 0;
...
var t:int = best(...);     // a local shadows the method of the same name
```

A local variable shadows a method of that name inside its own function, so
`best(...)` was a call on an `int`. Every row of the levels list went down with
it, and the list is how the editor is reached — which is why LEVEL EDITOR looked
dead while the editor itself was fine.

The local is `lowest` now and the call says `Records.best(...)`, so nothing can
shadow it again. On top of that, no single part of a row can take the row down
any more: the best time, the date and each button are asked for separately, and a
button that will not draw is replaced by a plain rectangle with the same word and
the same listener. A row is a row.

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
| `index.html` | The web editor page: the level editor itself, drawn in the browser. It runs the film with the Ruffle player in `player/ruffle/`, so it works in a browser that has no Flash at all. |

Keys: **F2** or **Ctrl+E** opens the level code screen from the menu,
**Ctrl+Alt+D** shows the diary.

The game has no editor of its own any more: maps are drawn in the browser
(`index.html`) and arrive in the game as a code. Its level screen is a code
box, a name, and **PLAY**, **SAVE**, **PUBLISH**, **PUBLISH UPDATE** and
**EXPLORE**; **MY LEVELS** is the maps kept on this machine.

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

## On the web

The same repository publishes the level editor as a site (Settings → Pages,
branch `main`, folder `/ (root)`): `index.html` runs the patched film on
**Ruffle**, which is in `player/ruffle/`, and the playtest happens in the box on
the page. Nothing there touches a game on your own machine. See
[README](README.md#the-site-github-pages).

## What is *not* going to work

Edge, Chrome and Firefox have no Flash: opening the `.swf` in one of them gives
a blank page, a download prompt or a black rectangle, and no diary. That is what
the launcher and the published site are for — the first runs it in a host that
has Flash, the second runs it on Ruffle inside the page.

## Why this is in the repository at all

"the game does not start" and "the film is broken" are different failures and
only one of them is the game's. A launcher that shows the loading bar and the
menu proves the file is fine and the host was at fault; a launcher that shows a
dark window prints *which* control problem it hit. The diary (`Ctrl+Alt+D`) is
the same test from inside the film.
