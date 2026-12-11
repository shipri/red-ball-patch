# Red Ball - Tournament Edition: patch build

A rebuild of the original Flash game (`Red Ball - Tournament Edition.swf`)
from its own decompiled ActionScript, so that new code can be added to it.
Everything the game is made of -- shapes, sounds, fonts, the timeline,
`SymbolClass` linkage, the embedded art -- is kept byte for byte from the
original file; only the code is recompiled, and everything it computes stays
the same, the Box2D physics above all.

## Build

```sh
./make.sh                 # or: JAVA=/path/to/java python3 tools/build.py
```

Needs `java` (for the compiler) and `python3`. Output goes to
`build/Red Ball - Tournament Edition.swf`. A clean build compiles 144 files
in about 100 seconds; the objects are cached in `build/work/pf`, so a build
after an edit only recompiles what changed, and

```sh
python3 tools/build.py --only game/src/Levels/Level_1.as
```

recompiles one source and re-wraps in a few seconds. `--force` redoes
everything.

## How the build works

The original SWF carries 230 `DoABC` tags, i.e. one compiled unit per source
file, and the AVM2 links them by name in the application domain. A recompile
has to produce the same layout; the compiler used here (Tamarin's `asc`)
wants a whole program at once, so:

1. **Program** -- all 142 sources in one pass (`-in` for all but the last
   file, the last as the program file), giving `program.abc`. This exists
   only as the symbol library for step 2.
2. **Per file** -- each source compiled on its own, importing `program.abc`
   *minus that file's own class traits* (`tools/filter_traits.py`, which
   edits the ABC's script trait list, so recompiling a file does not clash
   with its own imported definition). Each result is one script, one class
   or a handful, exactly like the original's per-file ABCs, and cross-file
   references resolve by name through the domain -- lazily, which is what
   makes static initialisers that touch other classes work.
3. **Wrap** -- the original SWF with its `DoABC` tags replaced by those 142,
   every other tag untouched (`tools/build_swf2.py`).

`tools/abclib.py` is a small AVM2 ABC reader/writer (constant pools, traits,
bytecode) used by steps 2 and 3; it round-trips the original ABCs byte for
byte.

## What is in here

| path | |
|---|---|
| `Red Ball - Tournament Edition.swf` | the original game, untouched |
| `release/Red Ball - Tournament Edition.swf` | the built game, committed because release assets cannot be uploaded from this environment; it is exactly what `make.sh` produces |
| `game/src/**/*.as` | the decompiled sources, with `[Embed]` asset lines dropped (the art comes from the original SWF's library instead) |
| `game/files_sorted.txt` | source order: superclasses first, which `asc` needs |
| `tools/build.py` | the build described above |
| `tools/*.py` | ABC reader/writer, trait filter, SWF wrapper |
| `tools/asc.jar` | Tamarin ASC 1.0 (MPL 2.0), the ActionScript 3 compiler |
| `tools/playerglobal.abc` | Flash Player 11.9 `playerglobal`, merged into one ABC, imported by every compile |
| `game/src/DiscordRPC.as` | Discord rich presence: a WebSocket client for the desktop client's local RPC server, and the RPC protocol on top |
| `game/src/ClientConfig.as` | the Discord application id, in one place |
| `leaderboard/worker.js` | the leaderboard: one Cloudflare Worker, one D1 database |
| `leaderboard/schema.sql` | the tables that worker needs -- `levels`, `runs`, `throttle`, `players`, and the `DROP TABLE runs` this version starts from |
| `game/src/Board.as` | the game's side of it: the worker's URL, and the calls |
| `game/src/Published.as` | publishing a level and finding one by ID: the level a run belongs to, and its key |
| `game/src/LevelScreen.as` | the card a typed-in ID opens: name, maker, ID, board, PLAY |
| `game/src/Levels.as` | the levels kept on this computer, in one `SharedObject` |
| `game/src/EditorLibrary.as` | those levels as tabs, with EDIT, NEW, DELETE (three asks) and the sort |

## Discord rich presence

The game shows the level it is on and how many times you have died, with the
level timer counting up, in Discord -- "Level 7: Box bridge / Deaths: 3 /
12:41 elapsed" -- or "Paused".  It is best effort and silent: no presence if
Discord is not running or anything goes wrong, and the game plays the same.

A bare SWF has no named pipes, so `DiscordRPC` speaks WebSocket to the
desktop client's local RPC server (`127.0.0.1:6463` and up), which is the one
transport it can reach: its own HTTP upgrade, masked frames, ping/pong, then
the RPC handshake and `SET_ACTIVITY`.  Because the client checks the
connection's `Origin` against the application's registered RPC origins, it
sends `Origin: http://localhost`.

The app id is baked in already (`1579785292880158793`, the "Red Ball"
Discord application); its avatar and name are what Discord shows, so no
image asset is sent.  To use another application, put its id in
`game/src/ClientConfig.as` (`applicationId`) and rebuild, or pass it at run
time as the flashvar `discord_id=<id>` -- which is what an embed does and
needs no rebuild.  The application must list `http://localhost` among its
RPC origins, or the client will refuse the connection.  Set the id to "0" and
nothing is attempted.

## Leaderboard

**PUBLISH** in the editor names a level, sends its code to the board and gets
back a **number**: 1 for the first level published, 2 for the next, and up.
That number is the level's ID, and it is what people share now -- it is short
enough to say out loud and to type.  The long code is still the level itself
(it is what a copy keeps, and it is still in the editor's **CODE** box to
export), but nobody types thirty characters of it into a field when `3` will
do.  The ID is filed with the level in the editor's own store, so playing that
level from the editor puts its runs on its board; change the level and it is a
different level again, and its runs go nowhere but this computer until it is
published.

**FIND A LEVEL** on the main menu asks for one of those IDs and opens the
level's card: its name, who made it, its ID, its board (**BOARD**), and **PLAY**,
which puts the level's code back into the editor's store and starts a run of it.
Runs are filed under the level's **ID**, so everybody playing a published level
shares one board and one replay list.  A level that was never published still
files under its code, which keeps local boards working offline.

This version's boards start clean: `leaderboard/schema.sql` drops `runs` and
`levels` before it makes the tables -- boards used to be keyed by a level's
code and are keyed by its ID now, and levels are numbered from a fresh table,
so no old row would ever be seen again.  Paste the file into the database
console once, then redeploy `leaderboard/worker.js`: it adds `POST /publish`
and `GET /level`, numbers levels as they come in, and still takes an ID *or* a
code wherever it used to take a code, so old links keep working.  Publishing
needs that redeploy -- against a worker that has never heard of `/publish`,
the editor answers "the board did not answer".

The board a level gets is its ID's board: after publishing, the editor plays
the level it just published, so the run lands on it.

Runs carry a name, a time and the ball's path, so any row can be watched back.

On the main menu, **SETTINGS** holds the one name every run is filed under
(kept in a `SharedObject`, so it is asked for once) and the game's theme --
**LIGHT**, the paper-and-ink look, or **DARK**, the tool board it started as --
kept in a `SharedObject` of its own and applied before anything is drawn, so a
copy of the game opens the way it was left.  **PLAYED LEVELS** lists the
levels this machine has played -- newest first, twenty-four of them, kept in a
`SharedObject` of their own.  Each row plays its level again, opens its board,
or drops it from the list; **DELETE** asks twice (it turns into `SURE?`) before
anything goes.  In the editor, **RANKS** in the top
bar asks the board for this level's fastest runs; **WATCH** on a row fetches
that run's replay, rebuilds the level from its code and plays the run back.
Finishing a run in a playtest submits it quietly -- no name set, no submission,
and nothing at all happens if the network is missing.

Finishing a run says what became of it in a line at the bottom of the game.
A run is measured against your own best time for that level first, kept in a
`SharedObject` (`RedBallRecords`) on this machine: slower than your best and it
says by how much and is filed nowhere; a personal best is kept, then sent, and
the line follows it -- "sending to the leaderboard...", then "filed as NAME #3"
or the reason it could not be.  A won playtest stays on screen so that line can
be read: **R** restarts, **L** opens the board, **P** pauses.

Names are claimed.  Each copy of the game makes a random token once; the first
token to send a name keeps it, and anyone else who sends the same name is filed
as `name_2`, `name_3` -- so a row is always one player, and the line tells you
which name you ended up with.

The board is also there *while you play*: **L** during a run (or **LEADERBOARD**
on the pause screen) puts it over the game, paused, and **WATCH** there plays a
run back in place -- same level, rebuilt from its code.  **ESC** or **L** closes
it and leaves the run paused where it was.

**Click a row** to pick it: picked rows are marked, and **WATCH PICKED (n)** at
the foot of the board plays them all at once -- the first is the world, and
every other one is a ball in its own colour following its own run, so a whole
board can be watched together and judged by eye.  **RACE** on a row starts the
level with that run's ball in it: it stands at the start until you press your
first key, then runs with you -- and it is on your clock, so a restart (**R**)
puts it back at the start too, and it waits there until you move again.

A raced run moves *frame for frame* rather than by the wall clock.  The level
steps its world a fixed 1/30 of a second per frame whatever the machine is
doing, so a run is recorded and played back against that same clock: the ghost
and your ball step together, and the ghost of a run that took you twelve
seconds is beside you for the same number of frames it took, at any frame
rate.

The board keeps one row per player per level: a better run replaces the old
one, and a worse one is answered with the row that already stands.

**WIPE MY RUNS** at the foot of the board deletes every run this copy of the
game put on that level, on the server and here: press it once and it asks
`DELETE YOUR RUNS HERE? CLICK AGAIN`, press it again and it goes.  Only this
machine's runs go -- the token that filed them is what it looks for -- along
with this machine's best time for the level.

A watched run is a recording played back, not a level played again: the ball
rolls and leans as it did, the jump sound comes where the run jumped, and every
part is wherever the run left it.  A bar along the bottom is the transport --
**PLAY**/**PAUSE**, **<** and **>** to step one sample, a track to drag through
the run, and the clock with the sample it is on (`0:04.400/0:12.300  45/124`).
The same three things the game is played with are **SPACE** (play/pause) and
the **arrow keys** (step).  The keys the player held are shown top right, the
three the game uses, so you can see when they went right, left or jumped.

**X**, top right, leaves the replay and puts the board back up, so a run can be
watched, closed, and the next one picked.  **ESC** goes back to the level
instead, paused at the start.

A replay is the world, not the keys.  The first record is a header -- the
level's own code, the sample spacing, and which layout slot each part came
from -- and each record after it is one sample of the run: the ball's place,
its angle and the keys it was holding, then how far every part that moved has
moved since the sample before:

    99999,3,100,12,3,7,19,...,29,<the level code>,...; 1633,1396,182,2,0,600,1500,0; ...

Places are tenths of a pixel and angles tenths of a degree, and a turn is
written the short way round, so a rolling ball and a spinning part come back
spinning the way they spun instead of being sent the long way between two
samples.  The samples are spaced in the level's own frames, not in wall-clock
milliseconds, so a run played back moves at exactly the speed the ball moves
at -- see the board, above.  Parts are named by the layout slot they were built from rather than
by the order they were built in, so a rebuild that cannot make one of them
cannot put the others out of step -- which is what used to send blocks
scattering across the level.  Only the parts that changed are listed, so a
level with a hundred parts costs what its few moving ones cost, and the whole
run is still only tens of kilobytes (samples thin out, doubling the spacing,
if a level has enough parts to make that tight).

Carrying the level code is what makes a replay one in one: a run is rebuilt
from the level it was actually made on, so a viewer who has never opened that
level sees it exactly, and an author who has edited it since still sees the
run on the level it was run on.  The parts' places travel too, so a block that
was pushed, stacked or toppled is back where the run left it rather than where
a fresh build would put it.  Positions are what happened, so a replay plays the
same on any machine, whatever the physics does there.

The run is timed in the level's own steps, not by the wall clock and not by
counting the frames the machine managed.  Box2D steps once a frame, so a heavy
map of polygons makes the game fall behind real time -- and a timer that
watched the wall clock, or one that assumed every frame was a thirty-first of a
second, charged the player for their machine: a run that took 13.247 seconds of
level came out on screen as 15.151.  `Replay.tick` is now handed the length of
one world step (`FRAME_MS`, 1000/30) rather than how long the frame took, and
adds it up in microseconds so a thousand steps do not drift a whole
millisecond: the clock reads `mm:ss.mmm` from that total, the board is given
the same number, and the step the run was sampled at goes with it
(`sample_ms` on `POST /submit`, handed back by `GET /replay`), so a replay
plays back at the speed the level was run at on any machine.

The clock starts with the first key pressed, not when the level appears, and
the one on screen is the one that is filed: the game's counter is set from the
run's own elapsed time every frame, so waiting at the start costs nothing and
the time the board gets is the time you watched.

`leaderboard/worker.js` is the whole server: `GET /top`, `GET /replay`,
`POST /submit`, `POST /wipe`, `GET /health` and the Flash policy at
`/crossdomain.xml`.  Replays stay plain numbers, so this build's recordings
need no new worker.  With
per-IP easing and a schema of two tables.  `leaderboard/README.md` has the
deploy as five steps.  Its address is in one place, `Board.URL` in
`game/src/Board.as` (with one alternate host to fall back to if the first
cannot be reached at all).

## Web level editor (`index.html`)

A whole level is easier to draw in a browser window than on the game's 550x400
stage, so the folder carries `index.html`: an editor that runs beside the game
and borrows everything from it.  Nothing is duplicated -- the blocks, their
pictures, the map format and the playtest all come from the SWF, through
`ExternalInterface` (`WebBridge`).

Put `index.html` next to `Red Ball - Tournament Edition.swf` and open the page
in something that still runs Flash -- Internet Explorer with the Flash ActiveX
control, or any browser with the plugin -- straight from the folder or from a
local server (`python3 -m http.server 8000`, then `http://localhost:8000/`;
`?swf=path/to/game.swf` points the page at a SWF kept somewhere else).

The page is **plain ES5** and that is not an accident: the host that still runs
Flash is Internet Explorer, which has no arrow functions, no `const`, no
template strings, no `Promise`, no `Map` and no `new ImageData`, so a page
written in modern JavaScript dies at the first line and never checks anything
-- which looks exactly like "stuck on loading".  It also says what it is doing
while it waits, in the corner and again in HELP: the SWF it is loading, whether
a Flash control exists at all (red), whether one exists but the game has not
answered (yellow: usually the original game, or the patched one loaded without
`allowScriptAccess`), and green once `rbInfo` comes back.  It tries
`Red Ball - Tournament Edition.swf`, then `release/...`, and the path can be
typed in HELP and loaded without reloading the page.

What the page asks for, and what the game answers:

| call | answer |
| --- | --- |
| `rbInfo` | the version, the stage size, how many symbols and blocks there are |
| `rbAssets` / `rbAsset(i)` | every library symbol by name, and one symbol as raw ARGB pixels, base64 |
| `rbBlocks` / `rbBlockIcon(k)` | the editor's block catalogue, and each block drawn with `ArtFactory` |
| `rbCode(level)` | a map code for a level the page built, made by `EditorState` itself |
| `rbParse(code)` | that code back as blocks |
| `rbPlay(level, name)` | hands the level to `EditorState`, takes the editor off the stage, jumps to the game's level frame and starts |

The page paints the pixels on a canvas (`BitmapData.getPixels` folded into
`ImageData`), so no PNG encoder is needed on either side.  **PLAYTEST IN GAME**
is the same thing the in-game editor's PLAY does: a playtest, not a saved level
-- the level is not written into the player's list, and the clock still starts
on the first key.  After starting, the game calls back to the page
(`rbFocusStage`) so the window can bring itself, and the keyboard, forward.

If the SWF is run on its own -- a projector, or a page that does not allow
script access -- `ExternalInterface` is not there, `WebBridge.install` writes
one line to Diag and the rest of the game does not know it exists.

**Two things that will freeze a Flash game, both of which this patch used to
do and no longer does.** The bridge is put up in the preloader's *frame*
script, never in its constructor: a page answering a call from a constructor
re-enters the player while it is still being built. And the page never knocks
before the film says `PercentLoaded() == 100`: `CallFunction` runs ActionScript
on the player's own thread, so a question arriving during frame 1 is the same
re-entry from the other side. Between them they are what "stuck on frame 1
with no logs" looks like. The constructor now also starts with `Diag.init`, so
when something does go wrong the diary exists to say what -- **CTRL+ALT+D**
in the game shows it.

**A control that does nothing is now on the record.** The menu's LEVEL
EDITOR chip was being clicked with nothing happening and nothing written down,
which leaves a player no way to say what went wrong. Three things follow from
that.

* The levels list is built inside a `try`: a list that will not build now says
  so on the menu in words instead of leaving a chip that does nothing, and
  `LevelsScreen` cannot come up blank -- if its rows cannot be read, it keeps
  its buttons and prints `COULD NOT READ THE LIST: ...` at the bottom.
* `Diag` gets `levels: click`, `levels: open` and `editor: open`, so the
  diary shows how far a click got.
* **F2 (or Ctrl+E) on the menu opens the editor**, and writes `key: editor`.
  The keyboard reaches the stage through the same path the diary's own
  Ctrl+Alt+D does, so it works whether or not the mouse is finding the chip --
  and if F2 opens the list while the chip does not, the fault is the chip's
  hit area and not the editor.

1.7.6 shipped two mechanisms that turned into a blank screen on a real player
and were withdrawn: a `loaderInfo.uncaughtErrorEvents` hook and a stage-wide
`getObjectsUnderPoint` probe.  **This film is SWF version 9**, and a class
named in the film that the player will not link takes the whole document class
down with it -- no frame 1, no diary, nothing to look at.  So: no Flash 10.1+
API in this codebase, however convenient, and nothing hooked at load time that
a player might refuse to link.

## The engine setting, and heavy levels

Box2D settles every contact by iterating, and a level of a thousand blocks has
a thousand contacts: ten passes over all of them, every frame, is what makes a
big map crawl.  **SETTINGS -> ENGINE** now chooses how many passes the solver
takes -- `ACCURATE` is ten, exactly as the game shipped; `BALANCED` is six and
`FAST` is four.  The step itself is the same length either way, so nothing
moves further or faster, only less firmly: fewer passes means a tall stack can
give a little under its own weight.

Independently of that, the per-frame cost that grows with the *number of
blocks* was the ball's 16-point hit test against every part, every frame --
16 `hitTestPoint` calls per block, whether or not the block was anywhere near
the ball.  `Level.Update` now takes the ball's own bounds once per frame and
only tests the parts whose bounds overlap them, which is the same answer for
every part that could have been touched and skips the rest.

## Personal bests on the saved levels list

The list of saved levels shows two lines a row: the level's name and the number
it was published as, then **BEST** (its personal best) and the day it last
changed.  A level's own record sits under its local number (`lv:<id>`), not
only under its map code -- a code changes every time a block moves, so a best
time keyed by the code alone would vanish the moment the level was edited.  A
run is filed under both, and the list reads the best of the number, the
published ID and the code, so times recorded by older versions still show.

## When the computer has no Flash any more

The game is a Flash film, and on Windows the only thing that can play real Flash
is the ActiveX control Internet Explorer used to host.  On a machine where IE has
been removed (creating its COM object fails with `REGDB_E_CLASSNOTREG`, so the
class no longer exists), no launcher can restore it.  Two routes ship here:

* **`Play Red Ball.cmd`** -- `mshta.exe`, the Windows HTML Application Host, with
  `Play Red Ball.hta`.  Same MSHTML engine as IE, no IE process.  The window
  opens maximised and hosts the film **as a document of its own** (the way IE
  played a `.swf`); the `<object>` tag does not attach in an HTA on such a
machine, which is what the report now says instead of pretending.
* **`Play Red Ball.cmd ruffle`** -- **Ruffle 0.8.0**, a Flash player written in
  WebAssembly, vendored in `player/ruffle/` and run in Edge.  No Flash, no IE,
  no CDN: `tools/fetch_ruffle.py` re-fetches it from npm if it needs replacing.

The download is built by `tools/make_launcher_zip.py`:
`release/red-ball-launcher.zip`.  Details in [`PLAYING.md`](PLAYING.md).

## The site (GitHub Pages)

The page is a site as well as a file.  `index.html`, `player/ruffle/` and the
built film in `release/` all sit in the repository root, so publishing the
repository publishes the editor -- there is no build step for the site and no
second copy of anything:

1. **Settings → Pages → Source: Deploy from a branch**, branch **`main`**,
   folder **`/ (root)`**, save.
2. Open `https://<user>.github.io/red-ball-patch/`.  The editor comes up with the
   game already running in the corner of the page.
3. Draw a level, **PLAYTEST IN GAME**, play it in the box, **BACK TO EDITOR**.

No Flash plugin is involved: the film runs on **Ruffle** (`player/ruffle/`,
0.8.0, MIT/Apache), which is the only way a current browser runs it at all.
Ruffle keeps the stage's 550x400 shape and letterboxes it -- fitted to the box,
never stretched.  `.nojekyll` is there so Pages serves the folder as it is.

The playtest client is the same patched film the desktop build uses, and on the
site it does one thing: the page hands it a level (`rbPlay`), the film builds it
and jumps to its own level frame, and **BACK TO EDITOR** puts the film back to
its start.  Nothing on the page can reach a game on your own machine --
`rbRemote` asks, gets nothing, and the playtest stays in the page.

### What a visit costs

- **The first visit** starts the film once and reads the whole library out of it —
  every block picture, every symbol — behind the loading screen, then **throws the
  player away**.  The reading is done in **runs**: `rbBlockIcons(from, count)` and
  `rbAssetsRange(from, count)` hand back six block pictures or four symbols in one
  answer, because a picture costs a base64 of raw pixels and every one of them used
  to be a separate crossing of the Ruffle boundary.  A film without those two
  callbacks falls back to `rbBlockIcon`/`rbAsset` one at a time. That library is kept in the browser (`localStorage`, `redball.lib.v1`,
  keyed on `LIB_VERSION`), so later visits open **straight into your maps with no film
  running at all**. `MY MAPS → READ THE GAME'S LIBRARY AGAIN` forces the read after a
  new build of the film.
- **Maps** live in `localStorage` (`redball.maps.v1`): new map, open, rename, delete,
  and every edit is saved into the map you have open as you draw.
- **A playtest is the only time a player exists.** `PLAYTEST IN GAME` mounts the film
  **inside the map window** — the same rectangle you build in, fitted, never stretched —
  hands it the level, and `EXIT PLAYTEST` (or Escape, or `SAVE & EXIT`, or switching
  tab or map) destroys it again — a wasm instance is 14 MB and keeps its own frame
  loop, so nothing of it is left running behind the editor.

### Getting the pictures out of a player that builds symbols lazily

`rbBlockIcon` draws a block by making a throwaway `Level_N`, pulling its named
children out and pooling them (`ArtFactory`). Flash hands those children over the
moment the level is constructed; a player that instantiates a symbol's timeline
lazily — Ruffle — has nothing to give in the same tick, which is why every block
came back as "no picture" and the editor drew squares.

`ArtFactory.take` now keeps its synchronous path (Flash, and the in-game editor,
are unaffected) and, when that yields nothing, **stands the level up on the stage
for a frame** (`ArtFactory.holder`, set by `Preloader`) and returns null for that
ask. The next ask harvests it. Both readers — the first-visit library read and the
palette — retry what came back empty (three passes at boot, four asks per palette
row), so the pictures arrive a frame later instead of never. `rbDiag` names any
block that still has no picture, with the level and the symbol name.

The boot read no longer fetches every library symbol's picture: the gallery is the
block catalogue now, and symbol pictures are read on demand from ASSETS.

### Where the library is kept

In **IndexedDB** (`redball.editor` / `lib`), not `localStorage`. Ninety-two block pictures
are about two megabytes of base64, which is right at the edge of the 5 MB string quota —
a read that had worked could still be lost on the next reload. IndexedDB takes the object
itself, has room, and survives a refresh. `localStorage` keeps a copy for the fast path,
and the settings page can read the library again or clear it.

`LIB_VERSION` is part of the stamp: change it and every visit re-reads. It stays at `lib7`
until the shape of a library actually changes.

### Pictures are `<img>`, never `<canvas>`

A palette of ninety-two rows was ninety-two canvases — ninety-two bitmaps the browser can
never take back, which is what crashed the left menu when it was scrolled. Every picture in
the palette and in ASSETS is an `<img>` with a data URL now: the browser decodes what is on
screen and throws the rest away.

A block's picture is also cropped to the pixels that are actually drawn
(`getColorBoundsRect`), so a sparse block no longer carries a big empty box — which was
the oversized hitbox as well as the oversized picture.

### Block settings

The film has always had per-block behaviour — `PartSettings` gives every block a kill
flag, an anchor flag and a track — but the page never sent any of it, so every block
behaved exactly like its name. The chips above the map now write `s: {k,a,m,v,r}` into
the map's block entry, and `rbPlay` carries it through `EditorBlocks` into `CustomLevel`:
**SAFE/DEADLY**, **FREE/ANCHORED**, **STILL/MOVE X/MOVE Y**, **SPEED 1–3**.

### The first load asks, and reads with the game actually running

A page that has no library — or a kept one that is short of pictures — stops at the boot
card and asks: **LOAD THE GAME**. That answer is the only time the film is asked for
hundreds of pictures. It is given a throwaway level to play (`READ_LEVEL`), because the
one state in which this film builds art reliably is while it is running a level; every
level is then stood up, the catalogue is read and every block picture is asked for, with
the progress and the film's own diary printed on the card. The result is saved, and from
then on nothing is read at boot at all — a complete library mounts no player.

`NOT NOW` keeps whatever is in hand and goes straight to the editor; pictures then
arrive only for the rows and cards that are actually looked at.

The reading film is silenced (`volume = 0`) — it is being read from, not listened to.

### Nothing runs behind an idle page

A Ruffle player left mounted kept its own frame loop going behind the editor: a full
550×400 film animating at 31 fps for a page that was doing nothing. After a read or a
playtest the player is `pause()`d (or destroyed when PRELOAD is off), `play()`d again for
a playtest or a read, and nothing is ever asked of a player that is not there — an
unanswered palette row is left unmarked so the next visit asks again.

Pictures are also asked for one at a time, once per block per visit
(`fullTried`/`pumpFull`), and only for what is actually on screen: the board asks for the
blocks it draws, the ASSETS page asks for the cards in the viewport.

### Picture quality

`rbBlockIcon(block, size)` takes a size: the palette's thumbnails are read once at 64
pixels and kept, and everything that is *drawn* — a block on the board, a tile in
ASSETS — asks for the picture at its own size (`size = 0`), keeps it for the visit and
throws it away at the end. That is why the board is sharp while the kept library stays
small enough for `localStorage`.

### The film has to be visible to be read from

The reading player is the full 550×400 canvas at the top of the page, with `#main` and
`header` painted over it at a higher stacking level and the loading overlay above that.
A player that is `display:none`, a couple of hundred pixels wide, or parked off the page
is not asked to draw — and art that is not drawn is not built, which is why the pictures
only ever appeared during a playtest, when the film was on screen at full size.

### Finishing a library that came up short

The first read cannot always reach every level in one go, so a short library is no longer
cached as if it were complete: `fillMissingPictures` keeps asking (with `rbWarmAll` to
give the film frames first) until every block has a picture, in the background, behind
whatever the visitor is doing, and saves the library when it is done. `iconsComplete()`
is what decides; a kept library that is short starts the fill 900 ms after boot, so the
page is usable immediately.

`rbCool` puts down every level that was stood up for a read — seventeen levels of Box2D
worlds left on the stage is a great deal of frames spent on nothing.

The page also keeps its own log (`#bootLog` on the loading screen, and
`SETTINGS → READ THIS PAGE'S LOG` afterwards), which carries the film's `[rb]` lines
verbatim: `art: level 15 gave 60 pieces` and so on.

### Standing the art up (`rbWarmAll`)

A symbol's timeline is built over a frame in Ruffle, so a level constructed and taken
apart in one tick hands over children with nothing drawn in them — which reads as "that
block has no picture" for **every** block in the game, and is exactly what the console
showed. `ArtFactory` now refuses to take a staged level apart until `getBounds` says it
has drawn something (at least 2×2), leaving it standing and trying again.

The page asks `rbWarmAll` before it reads anything: that stands up one throwaway level
for every level the catalogue uses, waits ~420 ms for a few frames, and then the block
pictures come back in one pass. The palette does the same on first use. Every failure is
still retried (three passes at boot with a 12 s ceiling, six asks per palette row at
260 ms), and `SETTINGS → READ IT` names any block that never arrived.

### Blocks are drawn where the game draws them

The catalogue's `w`/`h` for a block is its **collision shape**, not the size of its
art. `rbBlockIcon` therefore also hands back the art's own rectangle (`aw`, `ah`) and
its origin (`ox`, `oy`), in world pixels, and the editor draws the picture at that
rectangle on that origin — the same place `CustomLevel` puts the clip. Stretching the
picture to the collision shape, which is what the editor used to do, is why a level
could look one way on the board and another way in the playtest.

### Preloading, the assets page, and the film's own report

- `SETTINGS → PRELOAD THE GAME` keeps the film mounted between playtests (and after the
  first-visit library read), so a playtest is a `rbPlay` call rather than a load. Off by
  default: a wasm instance is ~15 MB and keeps a frame loop.
- `ASSETS` lists `rbAssets` and reads pictures with `rbAssetsRange` on demand; both mount
  a film only if none is up, and give it back afterwards unless preloading.
- `rbDiag` returns `Diag.report()` — what the film noted and the first thing that failed.
  `SETTINGS → READ IT` shows it.
- On the web the film's menu is stripped to one chip, **BACK TO THE EDITOR**, which calls
  `rbLeave` on the page: the playtest closes. A film run on its own keeps its menu.

### Where things sit on the map

The point a spawn is placed at is the **top of the ball**, not its middle: the film's
own editor drops a spawn that lands inside a block to `block top - 34`, and the ball
hangs under that point.  Clicking the top of a block here therefore snaps the spawn to
`block top - 34` on that block, which is what stops Box2D shoving a half-buried ball
out sideways.  Arrow keys nudge whatever is under the pointer by one pixel (ten with
Shift) when the grid is off, so a seam can be lined up by eye.

The film is loaded with `flashvars="bridge=1&remote=0"`.  That flashvar is the
whole handshake: without `bridge=1` the game installs no callbacks and is silent,
which is what kept the `rb*` dialogs from appearing in a plain browser.
`remote=0` says *there is no game on this machine to hand a level to*: without
it the film asks over `LocalConnection` whether a desktop copy is listening, and
under Ruffle that ask is a synchronous wait longer than the player's script
watchdog — the frame script is terminated and the film is dead before it draws
anything (`a script in this movie has taken too long to execute` in the
console).  A Flash control keeps `remote` on, because there the handoff to the
open game window is the point.  `?swf=` (or HELP → **swf path**) still overrides
which film the page loads.

## Running the web editor

1. Start the game and go to the level editor, then **FILE → THE WEB EDITOR IN index.html**.
   The game opens `index.html` in your browser (in a page it simply switches that page to the
   editor).  If it cannot open a browser, open `index.html` yourself from the game's folder.
2. The page puts the game in its own little window while it loads — that copy is the source of
   the blocks and their pictures.
3. **PLAYTEST IN GAME** hands the level back.  If the game you started in step 1 is still
   open, the level goes **there**, in the window you are playing in; the page says so
   ("sent to the game you have open").  If nothing is listening, it plays in the page's own
   window instead, and says that.

How the two find one another: Flash Player cannot open a port, but two copies of it on one
machine can talk over `LocalConnection`.  The copy running on its own — the projector, which
has no `ExternalInterface` — waits under the name `redball_web_editor`; the copy inside the
page asks whether anybody is there (`rbRemote`), and sends the level if so.  Both are local
files, so no cross-domain permission is involved.

## Level editor

The SWF's stage is 550x400 (4:3) and players show it scaled to whatever the
window is -- 800x600, usually -- so the editor is drawn against that stage and
fills it; PAL folds the palette away when you want the whole of it.

**LEVEL EDITOR** in the bottom-right stack of the main menu -- beside **PLAYED
LEVELS** and **FIND A LEVEL**, with **SETTINGS** up in the top right corner --
opens **YOUR LEVELS** first: one row per level kept on this computer, with what
it is called, the number it was published as (or `LOCAL`), the day it last
changed, and **EDIT**, **DELETE** and **CODE**.  **NEW LEVEL** starts one that
is not on the list until it is saved, and **CLOSE** goes back.  **DELETE** asks
three times -- `SURE?` and then `REALLY?` -- because there is nothing behind
it, and the game's own seventeen levels are not this list's business.

The editor takes the whole screen, and **PLAY** in it plays what you built.  It is drawn in the
game's own style: white panels with rounded corners and thick black ink,
grass-green buttons with a fat shine across the top, red for anything that
bites, yellow for a heading, and every word in **Kronika**, the hand-drawn face
the game itself is written in (the one on "Select level" and the pause menu) --
embedded in the SWF, so it looks the same on every machine.  `Skin` holds those
colours and the panel, button and rule drawing; a button says what it *means*
where it is made, and the look comes from there.  `Skin.applyTheme` turns the
same names towards paper or towards ink, so every screen is drawn in whichever
theme SETTINGS picked without a second set of drawing code.

Labels measure the line they carry and centre it in the box they are put in,
and the editor's bars are laid out from the words on their buttons rather than
from numbers guessed for an older, narrower face -- which is what keeps text
inside its button as the words change.

**The top bar is seven buttons, not sixteen.**  Zoom out, **FIT**, zoom in, and
**PLAY** stand on their own; everything else lives in one of three drawers --
**VIEW**, **EDIT**, **FILE** -- that open under their button, the way a tool
bar groups itself.  VIEW holds the parts panel, the grid snap, whether the left
button places or pans, and FIT; EDIT holds undo, redo and erase-everything;
FILE holds **MY LEVELS**, **SAVE**, **PASTE A MAP CODE**, **PUBLISH**,
**LEADERBOARDS** and **EXIT**.  A line of a drawer says what it will do as it
stands now (`GRID SNAP: ON`, `HIDE THE PARTS PANEL`), clicking anywhere else or
pressing Escape shuts it, and right-clicking a drawer line pins it to the head
of the bar in the saved `SharedObject` if you would rather have it always out.

The strip along the bottom says what things *do*: it names the block under the
pointer, and the line beneath it explains whatever is under the mouse -- point
at **KILL** and it reads `KILL: THE BALL DIES WHEN IT TOUCHES THIS BLOCK.
CLICK FOR SAFE` -- with the selected block's own settings when nothing is being
pointed at, and how to begin when nothing is selected either.  **PAL** folds
the parts panel away, and the panel carries its own background and edge, so
folding it leaves the map across the whole width instead of a pale column of
nothing; the canvas mask widens to match.

The editor is put together in phases -- the store, the catalogue, the chrome,
the board, the palette, the view, the layout -- and each is wrapped: if one
throws, it is named in a red strip under the bar (`PART OF THE EDITOR IS
MISSING: CHROME/BAR`) and noted to Diag as `!! editor/chrome/bar`, and the
rest still runs, so a missing piece can be reported instead of taking the
whole screen down.  The bar and the part chips are named one at a time in
Diag (`bar: play`, `part: kill`), and `Skin.chip` catches its own drawing
calls and writes down the size and colour it was given, because a player that
refuses one number in a `drawRoundRect` throws #2007 and stops the frame.

**The editor does not save by itself.**  It holds one level at a time and knows
whether that level is a saved one or a new one; **SAVE** is the only thing that
writes it to the list, and the first save asks for a name.  Publishing is not a
save either: a level published before it was saved stays unsaved, and a saved
level keeps its number once it has one -- editing it afterwards does not move
its board, because its runs belong to that number from then on.  **LEVELS** in
the editor's bar opens the same list over the level, and picking one swaps the
editor onto it; **CODE** in a row opens that level with its long code in a box.

**Layers.**  A part is picked by what is drawn on top, not by what was placed
last, so a part laid inside another one is reached by the pointer as soon as it
is in front.  With a part selected, **PAGE UP** (or `]`) brings it forward
through the drawing order and **PAGE DOWN** (or `[`) sends it back; the status
line says which layer it is on.

The palette down the left is every distinct clip the seventeen levels place,
211 of them, each with the block's *own art* for a picture: the art is copied
from the levels themselves -- `ArtFactory` keeps a pool per block and asks the
level it came from for another copy -- so what you place is the real thing,
physics included.  The six tabs filter the list by what a block does (what
stands still, what moves, what kills, walls, the rest), the line at the bottom
says what the block you picked is and how big, and `<`/`>` page through.

| | |
|---|---|
| the box under the tabs | search the palette by name |
| click a row | pick that block |
| click the level | place it (drag to line it up) |
| `R` / `Shift+R` | turn the block 15 or 90 degrees |
| `C` | copy the block under the pointer |
| `Del` | erase it |
| `Z` | undo (UNDO / REDO buttons too) |
| SNAP / `G` (in VIEW) | keep blocks on the 10 pixel grid, or place them freely |
| right-drag, arrows, WASD | move the view |
| wheel, `+` / `-`, FIT | zoom |
| PLACE / PAN | what the left button does |
| PAL (in VIEW) | fold the palette away for the whole screen |
| row 1 / row 2 | set where the ball starts, and the exit |
| click a placed block | select it, to set what it does (see below) |
| click a placed block | select it, to set what it does (see below) |
| SAVE / LOAD | the level as a text code, or as a `.rb1l` file |
| in a playtest, `P` | pause, then **BACK TO EDITOR** |
| CLR / EXIT | empty it / back to the menu |

SAVE copies the code to the clipboard and shows it; LOAD takes a pasted one,
or opens a `.rb1l` (the same string in a file, saved through the file dialog
when the player has one).  The code is base36 with fixed widths so a block
costs eleven characters -- `ii` the block, `xx`/`yy` its place in tens of
pixels biased by 512, `r` its angle in steps of 15 degrees, `pp` what the
block does and `tt` how far it travels -- and carries a two character
checksum, so a mangled paste is refused instead of half-loaded.  A forty-block
level is under 500 characters, and older codes still load (they get the
defaults).  The
level is also kept in the shared object `RedBallEditor`, saved after every
change.

### What a block does

In the game a block's behaviour is not in its art, it is in its level's code:
level 7's platforms move because `Level_7.as` moves them, level 11's stars
kill because its `Update` says so.  A block placed in the editor has no level
of its own, so each one carries its own settings, and the strip along the
bottom sets them for the block you clicked:

| | |
|---|---|
| KILL / SAFE | touching it kills the ball (`PlayerDie`), as a star does |
| ANCHOR / FREE | ANCHOR is bolted down (a static body); FREE falls and can be shoved |
| SIDE | travels sideways on its own, turning round at the ends of its track |
| UP | travels up and down, the same way |
| SLOW / NORM / FAST | 45, 90 or 180 pixels a second |
| `-` / PX / `+` | how far it goes.  AUTO is a multiple of the block's own width; `+` and `-` make it a length you choose, and dragging the square handle at the end of the green track sets it directly |
| X | back to what the block is by name |

A moving block draws its track on the level as soon as it moves -- a line
from where it sits to where it turns round, with the selected block's ends
marked -- so the way it goes is visible before you play it.

The chips are always on show, greyed until a block is picked, and the line
above them says in words what the block will do; that is why the chrome
around them is small (palette 122 wide, rows 20 high, bar 20): the two text
lines at the bottom are the room.

Defaults come from the block's name and from what its own level made of it,
so a `killStar` starts out killing, a `movePlatform` starts out moving and a
platform starts out solid; the settings then change it one block at a time,
and every change is undoable and saved with the level.  In the playtest
(`CustomLevel`) a killer is checked against the ball's contacts each frame, a
mover is pushed along its track so whatever stands on it is carried, and a
loose part is left to gravity.

PLAY builds the level with the game's own code (`CustomLevel`, a `Level`
subclass doing what `Level_1.as` does: `CreateBodyAt` per block,
`SetStartPosition`, `SetAim`), so the ball, camera, timer, deaths and Discord
presence behave as in a built-in level; falling off the bottom kills you.
The clock waits in a playtest, as it does on level 1, and starts on the first
move or jump.  `P` pauses, and the pause screen has **BACK TO EDITOR** for the
level you came from.

Blocks are picked by the pixels they draw, and the outline is drawn round
what is drawn -- not round the whole bounding box, which takes in invisible
helpers some levels keep about -- so a block that looks small is small to
click, too.

A ball that starts in mid-air can only fall, so the editor checks the start
before handing over: a dashed line shows what the ball will land on (red if
nothing), and PLAY lifts the ball out of any block it is standing in and, over
a void, moves it above the block nearest the middle of the view.  If no start
was placed at all it is put above what you built rather than at the default,
so the level you made is what you play.

The catalogue (`game/src/EditorBlocks.as`) is generated from the levels'
`PlaceObject` records by `tools/editor_blocks.py`; run it again after changing
a level.  Clips whose name the level computes at run time (`"box" + i`) are
matched as a wildcard (`box*`).

## Where the code goes in the file

The ABCs go where the original had its first one: after
`FileAttributes`/`SetBackgroundColor`/the shape and `PlaceObject` tags, before
`SymbolClass`. That is not cosmetic -- `FileAttributes` must be the first tag
of a SWF, and it is the tag that carries the "this is ActionScript 3" flag, so
a file whose code comes ahead of it can be rendered by a player that never
runs a line of its script (the symptom: a first frame that never moves on).

## When it gets stuck

The game keeps a short log of its own startup -- the constructor, the save
file, which frame scripts ran, the first exception -- and shows it on demand:
press **Ctrl+Alt+D** (or pass the flashvar `diag=1` in an embed) and the
report appears in the top-left corner, starting with the timeline frame it is
on (`frame 3/6`).  It is in the shipped file; nothing is drawn until it is
asked for, and it costs a few strings.

`tools/build.py --single` wraps every class in one ABC, the way a normal
mxmlc build does; the runtime used here rejects that layout (error 1007 in a
static initialiser), so it is experimental.

## Notes on the decompilation

* `movie_fla.*`, `fl.*`, `caurina.*`, `com.midasplayer.*` are the original
  libraries as decompiled; they compile as they are.
* `src/Game.as` is the class `Game` the game's `SymbolClass` links to. The
  decompiler also produced a second, older `Game` (`Game_2.as`); it is
  renamed `Game_Old` so both can live in one domain, and it is unused.
* Text that was baked into images stays baked; new text (menus, HUD, editor)
  is drawn with `TextField`s.
