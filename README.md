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

## Level editor

**Play** in the menu gives the level select; the **LEVEL EDITOR** button at the
bottom of it opens the editor, and **PLAY** in the editor plays what you built.

The palette on the left lists every block the game has -- all 211 distinct
clips used by the 17 levels, with their real art, since the art is taken from
the levels themselves: the editor keeps a pool per block and asks the level it
came from for another copy (`game/src/ArtFactory.as`), so a placed block
behaves exactly like the one in the game, physics included.  `<` and `>` page
through the list ten at a time.

| | |
|---|---|
| click a palette row | pick that block |
| click the canvas | place it (drag it to line it up) |
| `R` | turn the block a quarter turn |
| right-click a block | remove it |
| row 1 / row 2 | set the ball's start, and the exit |
| arrow keys, `Delete`, `Backspace` | pan the view, remove the last block |
| SAVE | write the level to the shared object `RedBallEditor` |
| CLEAR | empty it |
| EXIT | back to the level select |

The level is built at play time by `game/src/CustomLevel.as`, a subclass of the
game's `Level` that does what `Level_1.as` does -- `CreateBodyAt` for every
block, `SetStartPosition`, `SetAim` -- so the ball, the camera, the timer, the
death counter and Discord presence all behave as in a built-in level.  Falling
off the bottom of the world kills the ball, as it should.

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
