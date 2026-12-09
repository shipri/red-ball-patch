#!/usr/bin/env python3
"""Build the one-file download: the game, the launcher and the page, in a zip.

Everything the player needs, flat, inside a single `red-ball` folder -- extract
and double-click Play Red Ball.cmd.  The zip is written from whatever is in
release/ and launcher/ right now, so run this after a build.
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "release", "red-ball-launcher.zip")
FOLDER = "red-ball"

FILES = [
    ("release/Red Ball - Tournament Edition.swf", "Red Ball - Tournament Edition.swf"),
    ("launcher/Play Red Ball.cmd", "Play Red Ball.cmd"),
    ("launcher/Play Red Ball.hta", "Play Red Ball.hta"),
    ("index.html", "index.html"),
]

README = """Red Ball - Tournament Edition
=============================

1. Extract this folder anywhere (Desktop is fine).
2. Double-click   Play Red Ball.cmd

That is the whole thing.  The .cmd starts Internet Explorer through COM --
Windows still allows that even though double-clicking iexplore.exe now hands you
Edge -- and IE hosts the Flash film the way it always did.  If IE cannot be
created at all, it falls back to the Windows HTML Application Host (mshta.exe),
which hosts the same control itself.

In the game:
   F2  or  Ctrl+E     the level editor (the levels kept on this computer)
   Ctrl+Alt+D         the diary -- what the game has been doing, in words

The other files
---------------
Play Red Ball.hta   the game window itself; the .cmd starts this
index.html          the web editor page, for a browser that still has Flash
Red Ball - Tournament Edition.swf
                    the game. Keep it next to the launcher.

If nothing opens
----------------
* Windows may refuse to run a file it downloaded.  Right-click
  Play Red Ball.cmd, choose Properties, tick Unblock, then OK.
* If a dark window appears with a message in it, that message says which of the
  two it hit: the page could not host the control, or the control would not
  play the file -- and the file is the one named in it.
* Edge, Chrome and Firefox cannot run Flash films.  Double-clicking the .swf
  opens Edge, and Edge shows an empty page -- that is the browser, not the game.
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

    print("%s: %d bytes" % (os.path.relpath(OUT, ROOT), os.path.getsize(OUT)))


if __name__ == "__main__":
    main()
