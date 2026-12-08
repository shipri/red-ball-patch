"""Which source file declares which class, from the decompiled sources."""
import re

PKG_RE = re.compile(r'\bpackage\s*([\w.]*)\s*(?:\{|$)', re.M)
CLASS_RE = re.compile(r'^\s*(?:public\s+|final\s+|dynamic\s+|internal\s+)*class\s+(\w+)', re.M)


def class_files(order):
    """(package, class) -> source file, scanning each file in order."""
    m = {}
    for f in order:
        text = open(f, encoding='utf-8', errors='replace').read()
        events = []
        for mm in PKG_RE.finditer(text):
            events.append((mm.start(), 'pkg', mm.group(1)))
        for mm in CLASS_RE.finditer(text):
            events.append((mm.start(), 'class', mm.group(1)))
        events.sort()
        pkg = ''
        for _pos, kind, val in events:
            if kind == 'pkg':
                pkg = val
            else:
                m[(pkg, val)] = f
    return m


def files_of(order, cw):
    out = {}
    for key, f in cw.items():
        out.setdefault(f, []).append(key)
    return out
