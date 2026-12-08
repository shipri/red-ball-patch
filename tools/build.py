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

Each file's ABC is kept in build/work/pf, so a rebuild only compiles the
files that changed; `--only game/src/X.as` recompiles one file and re-wraps.

usage: python3 tools/build.py [--out build/game.swf] [--only game/src/X.as] [--force]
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
    ap.add_argument('--only', help='recompile one source, reusing the cached objects')
    ap.add_argument('--force', action='store_true', help='recompile even when up to date')
    ap.add_argument('--single', action='store_true',
                    help='wrap one ABC holding every class, as the original does, '
                         'instead of one ABC per file')
    args = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    order = [l.strip() for l in open(ORDER) if l.strip()]
    files = [os.path.join(ROOT, 'game', f) for f in order]
    j = java()

    wanted = None
    if args.only:
        wanted = os.path.abspath(args.only if os.path.isabs(args.only) else os.path.join(ROOT, args.only))
        if not os.path.exists(os.path.join(WORK, 'program.abc')):
            raise SystemExit('--only needs a previous full build')
        wanted = os.path.normpath(wanted)

    t0 = time.time()
    program = os.path.join(WORK, 'program.abc')
    newest = max([os.path.getmtime(f) for f in files] + [os.path.getmtime(ORDER)])
    if wanted is None and os.path.exists(program) and os.path.getmtime(program) > newest \
            and not args.force and not args.only:
        print('program.abc up to date')
        cmd = None
    else:
        cmd = [j, '-Xmx2g', '-jar', ASC, '-AS3', '-import', PG]
    if cmd is not None:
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

    if args.single:
        os.makedirs(os.path.dirname(args.out), exist_ok=True)
        raw, comp = build_multi(args.original, [('', open(program, 'rb').read())], args.out)
        print('%s: %d bytes raw, %d compressed, 1 abc tag' % (args.out, raw, comp))
        return

    pf = os.path.join(WORK, 'pf')
    os.makedirs(pf, exist_ok=True)
    abcs = []
    built = 0
    for n, f in enumerate(files):
        name = '%03d_%s.abc' % (n, os.path.basename(f)[:-3])
        cached = os.path.join(pf, name)
        src_time = os.path.getmtime(f)
        if wanted is not None:
            if os.path.normpath(f) != wanted:
                if not os.path.exists(cached):
                    raise SystemExit('no cached abc for %s' % f)
                abcs.append((os.path.relpath(f, SRC), open(cached, 'rb').read()))
                continue
        elif not args.force and os.path.exists(cached) and os.path.getmtime(cached) > max(src_time, os.path.getmtime(program)):
            abcs.append((os.path.relpath(f, SRC), open(cached, 'rb').read()))
            continue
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
        os.replace(out, cached)
        built += 1
        if built % 20 == 0:
            print('  %d/%d files (%.1fs)' % (n + 1, len(files), time.time() - t0))
    print('compiled %d of %d files (%.1fs)' % (built, len(files), time.time() - t0))

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    raw, comp = build_multi(args.original, abcs, args.out)
    print('%s: %d bytes raw, %d compressed, %d abc tags' % (args.out, raw, comp, len(abcs)))


if __name__ == '__main__':
    main()
