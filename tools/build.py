"""Compile the game from game/src into a SWF.

The sources are the decompiled original, recompiled with the Tamarin ASC
compiler.  Flash's own compiler lays a project out as one ABC (one script)
per file, linked by name in the application domain, which is what this
does:

1. all files in one program (`-in ... last`), giving `program.abc`, the
   library every file is compiled against;
2. each file on its own, importing `program.abc` without that file's own
   class traits (see filter_traits.py), so the file's classes are defined
   once, in its own ABC;
3. the original SWF with its 230 DoABC tags replaced by these 142, every
   other tag (shapes, sounds, fonts, timeline, SymbolClass) kept byte for
   byte -- which is what keeps the art and the physics exactly as they are.

usage: python3 tools/build.py [--out build/game.swf] [--jobs N]
"""
import argparse
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

from build_swf2 import build_multi  # noqa: E402

ORIGINAL = os.path.join(ROOT, 'Red Ball - Tournament Edition.swf')
SRC = os.path.join(ROOT, 'game', 'src')
ORDER = os.path.join(ROOT, 'game', 'files_sorted.txt')
ASC = os.path.join(HERE, 'asc.jar')
PG = os.path.join(HERE, 'playerglobal.abc')
WORK = os.path.join(ROOT, 'build', 'work')


def java():
    if os.environ.get('JAVA'):
        return os.environ['JAVA']
    from shutil import which
    j = which('java')
    if j:
        return j
    # the sandbox's JDK, unpacked from the jdk4py wheel
    try:
        import jdk4py
        return os.path.join(jdk4py.JAVA_HOME, 'bin', 'java')
    except Exception:
        pass
    raise SystemExit('no java found: set JAVA=/path/to/java')


def run(cmd, ok_codes=(0,), **kw):
    r = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if r.returncode not in ok_codes:
        raise SystemExit('failed: %s\n%s\n%s' % (' '.join(cmd), r.stdout[-3000:], r.stderr[-3000:]))
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', default=os.path.join(ROOT, 'build', 'Red Ball - Tournament Edition.swf'))
    ap.add_argument('--original', default=ORIGINAL)
    args = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    order = [l.strip() for l in open(ORDER) if l.strip()]
    files = [os.path.join(ROOT, 'game', f) for f in order]
    j = java()

    t0 = time.time()
    program = os.path.join(WORK, 'program.abc')
    cmd = [j, '-Xmx2g', '-jar', ASC, '-AS3', '-import', PG]
    for f in files[:-1]:
        cmd += ['-in', f]
    cmd += [files[-1]]
    # asc writes the abc beside the source file it compiled last
    produced = files[-1][:-3] + '.abc'
    if os.path.exists(produced):
        os.remove(produced)
    run(cmd, ok_codes=(0, 2), cwd=WORK)
    if not os.path.exists(produced):
        raise SystemExit('no program abc: %s' % produced)
    os.replace(produced, program)
    print('program.abc %d bytes (%.1fs)' % (os.path.getsize(program), time.time() - t0))

    abcs = []
    for n, f in enumerate(files):
        imp = os.path.join(WORK, '_import.abc')
        if os.path.exists(imp):
            os.remove(imp)
        run([sys.executable, os.path.join(HERE, 'filter_traits.py'), program, imp, f, '--order', ORDER],
            cwd=ROOT)
        run([j, '-Xmx1g', '-jar', ASC, '-AS3', '-import', PG, '-import', imp, f], ok_codes=(0, 2), cwd=ROOT)
        out = f[:-3] + '.abc'
        if not os.path.exists(out):
            raise SystemExit('no abc for %s' % f)
        abcs.append((os.path.relpath(f, SRC), open(out, 'rb').read()))
        os.remove(out)
        if (n + 1) % 20 == 0:
            print('  %d/%d files (%.1fs)' % (n + 1, len(files), time.time() - t0))
    print('compiled %d files (%.1fs)' % (len(files), time.time() - t0))

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    raw, comp = build_multi(args.original, abcs, args.out)
    print('%s: %d bytes raw, %d compressed, %d abc tags' % (args.out, raw, comp, len(abcs)))


if __name__ == '__main__':
    main()
