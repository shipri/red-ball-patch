#!/usr/bin/env python3
"""A static server for the editor page that never lets a browser cache anything.

The editor is changed often and a browser that keeps an old copy looks exactly
like a broken page -- the version badge, the flashvars and the film all lie
about which build is running, and time goes into chasing a bug that was already
fixed.  `python3 -m http.server` sends no cache headers at all, which lets a
browser reuse what it has; this one says `no-store` for every response and
works as a plain static server otherwise.

    python3 tools/serve.py            # http://localhost:8080/
    python3 tools/serve.py 9000       # another port
"""

import os
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class NoStore(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def log_message(self, fmt, *args):
        # a page that reloads itself a dozen times is noise, not a log
        if args and str(args[0]).endswith("ruffle_web_bg.QDRSAAAZ.wasm"):
            return
        super().log_message(fmt, *args)


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    handler = partial(NoStore, directory=ROOT)
    httpd = ThreadingHTTPServer(("0.0.0.0", port), handler)
    print("serving %s on http://0.0.0.0:%d/ (no-store)" % (ROOT, port), flush=True)
    httpd.serve_forever()


if __name__ == "__main__":
    main()
