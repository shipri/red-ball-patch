#!/bin/sh
# Build the patched SWF.  Needs java (ASC is a jar) and python3.
#   JAVA=/path/to/java ./make.sh
# Output: build/Red Ball - Tournament Edition.swf
set -e
cd "$(dirname "$0")"
exec python3 tools/build.py "$@"
