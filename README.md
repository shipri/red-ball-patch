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

## Where the code goes in the file

The ABCs go where the original had its first one: after
`FileAttributes`/`SetBackgroundColor`/the shape and `PlaceObject` tags, before
`SymbolClass`. That is not cosmetic -- `FileAttributes` must be the first tag
of a SWF, and it is the tag that carries the "this is ActionScript 3" flag, so
a file whose code comes ahead of it can be rendered by a player that never
runs a line of its script (the symptom: a first frame that never moves on).

## When it gets stuck

`game/src/Diag.as` holds a compile-time switch (`enabled`) that draws the
timeline frame, how far the constructor got, whether the save file opened and
the first exception into the top-left corner. Build with it on to get a report
from a machine that cannot be debugged directly:

```sh
# set Diag.enabled = true, then
python3 tools/build.py --out "build/diagnostic.swf"
```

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
