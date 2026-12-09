#!/usr/bin/env python3
"""Build the one-file download: the game, the launchers and the player.

Everything the player needs, flat inside a single `red-ball` folder -- extract
and double-click Play Red Ball.cmd.  The zip is written from whatever is in
release/, player/ and the launcher files right now, so run it after a build.
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "release", "red-ball-launcher.zip")
FOLDER = "red-ball"

FILES = [
    ("release/Red Ball - Tournament Edition.swf", "Red Ball - Tournament Edition.swf"),
    ("Play Red Ball.cmd", "Play Red Ball.cmd"),
    ("Play Red Ball.hta", "Play Red Ball.hta"),
    ("Play Red Ball (Ruffle).html", "Play Red Ball (Ruffle).html"),
    ("index.html", "index.html"),
    ("player/ruffle/ruffle.js", "player/ruffle/ruffle.js"),
    ("player/ruffle/ruffle_web_bg.QDRSAAAZ.wasm", "player/ruffle/ruffle_web_bg.QDRSAAAZ.wasm"),
    ("player/ruffle/VERSION.txt", "player/ruffle/VERSION.txt"),
    ("player/ruffle/LICENSE_MIT", "player/ruffle/LICENSE_MIT"),
    ("player/ruffle/LICENSE_APACHE", "player/ruffle/LICENSE_APACHE"),
]

README = """Red Ball - Tournament Edition
=============================

1. Extract this folder anywhere (Desktop is fine).
2. Double-click   Play Red Ball.cmd

If the window that opens reports that the film is not playing, do this:

3. Double-click   Play Red Ball.cmd ruffle

That runs the game on Ruffle, a Flash player written in WebAssembly, inside
Edge -- no Adobe Flash needed at all.  Everything else in this folder is there
for one of those two routes:

  Play Red Ball.cmd              the two routes above
  Play Red Ball.hta              the window the first route opens: maximised,
                                 the film filling it, with a report bar that
                                 steps aside after four seconds
  Play Red Ball (Ruffle).html    the emulator page (needs player\\ruffle)
  player\\ruffle                 Ruffle itself, MIT OR Apache-2.0
  Red Ball - Tournament Edition.swf
                                 the game
  index.html                     the web editor page

The window (Play Red Ball.cmd)
------------------------------
It opens maximised and hands the film the whole window.  MSHTML hosts a .swf
as a document of its own -- the way Internet Explorer played one when you
double-clicked it -- which is the route that works here; the <object> tag does
not attach in an HTML Application on this machine.  A bar at the top shows the
Flash version, the file and the route for four seconds, then steps aside.
"report" in the top-left corner brings it back.  Its buttons reload the film,
switch between a maximised and a small window, and hand over to Ruffle.

In the game
-----------
   F2  or  Ctrl+E     the level editor (the levels kept on this computer)
   Ctrl+Alt+D         the diary -- what the game has been doing, in words

Why there are two routes
------------------------
The game is a Flash film. On Windows the only thing that can play real Flash is
the ActiveX control, which Internet Explorer used to host. On a machine where
Internet Explorer has been removed (its COM class is unregistered), nothing can
host that control any more -- which is not a fault in the game, and not
something a launcher can fix. Ruffle is the way out: it is not Flash, it is a
reimplementation, and it runs in a browser that is still supported.

If nothing opens at all
-----------------------
* Windows may refuse to run a file it downloaded: right-click Play Red Ball.cmd,
  Properties, tick Unblock, OK.
* "mshta.exe is not recognized" means the HTML Application Host is gone too;
  then only the ruffle route is left: Play Red Ball.cmd ruffle.
"""


def main():
    for src, _ in FILES:
        path = os.path.join(ROOT, src)
        if not os.path.exists(path):
            raise SystemExit("missing: " + src)

    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zf:
        def add(name, data):
            info = zipfile.ZipInfo(FOLDER + "/" + name)
            info.date_time = (2024, 1, 1, 0, 0, 0)
            info.external_attr = 0o644 << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            zf.writestr(info, data)

        add("README.txt", README.replace("\n", "\r\n").encode("utf-8"))
        for src, name in FILES:
            with open(os.path.join(ROOT, src), "rb") as fh:
                add(name, fh.read())

    size = os.path.getsize(OUT)
    print("%s: %d bytes (%.1f MB)" % (os.path.relpath(OUT, ROOT), size, size / 1048576.0))


if __name__ == "__main__":
    main()
