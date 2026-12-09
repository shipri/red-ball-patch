#!/usr/bin/env python3
"""Put Ruffle's self-hosted web build into player/ruffle/.

The player is vendored rather than fetched at play time: the game has to work
with no network, and a page on file:// cannot be trusted to reach a CDN.

    python3 tools/fetch_ruffle.py [version]

Default version is what VERSION.txt in player/ruffle/ already names.
"""
import io
import os
import sys
import tarfile
import urllib.request

VERSION = "0.8.0"
WANT = {
    "package/ruffle.js": "ruffle.js",
    "package/ruffle_web_bg.QDRSAAAZ.wasm": "ruffle_web_bg.QDRSAAAZ.wasm",
    "package/LICENSE_MIT": "LICENSE_MIT",
    "package/LICENSE_APACHE": "LICENSE_APACHE",
}

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "player", "ruffle")


def main():
    version = sys.argv[1] if len(sys.argv) > 1 else VERSION
    url = "https://registry.npmjs.org/@ruffle-rs/ruffle/-/ruffle-%s.tgz" % version
    print("fetching", url)
    with urllib.request.urlopen(url, timeout=120) as r:
        blob = r.read()
    print("  %d bytes" % len(blob))

    os.makedirs(OUT_DIR, exist_ok=True)
    got = 0
    with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tar:
        for member in tar.getmembers():
            name = WANT.get(member.name)
            if not name:
                continue
            with open(os.path.join(OUT_DIR, name), "wb") as fh:
                fh.write(tar.extractfile(member).read())
            got += 1
            print("  wrote player/ruffle/" + name)
    if got != len(WANT):
        raise SystemExit("expected %d files, wrote %d -- package layout changed?"
                         % (len(WANT), got))
    print("done.  If the version changed, update player/ruffle/VERSION.txt.")


if __name__ == "__main__":
    main()
