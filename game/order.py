import os
import re

SRC = 'src'
files = []
for root, dirs, fs in os.walk(SRC):
    for f in fs:
        if f.endswith('.as'):
            files.append(os.path.join(root, f))

decl = {}     # qualified name -> file
pkgof = {}
extends = {}  # file -> [names]
for p in files:
    s = open(p, encoding='utf-8', errors='surrogateescape').read()
    # package name
    m = re.search(r'^\s*package\s*([\w.]*)\s*(?:\{|$)', s, re.M)
    pkg = m.group(1) if m else ''
    for m in re.finditer(r'^\s*(?:public\s+|internal\s+|final\s+|dynamic\s+)*class\s+(\w+)(?:\s+extends\s+([\w.]+))?(?:\s+implements\s+([\w.,\s]+))?', s, re.M):
        name = (pkg + '.' + m.group(1)) if pkg else m.group(1)
        decl[name] = p
        pkgof[p] = pkg
        deps = []
        if m.group(2):
            deps.append(m.group(2))
        if m.group(3):
            deps += [x.strip() for x in m.group(3).split(',') if x.strip()]
        extends[p] = deps

order = []
seen = set()
visiting = set()


def visit(p):
    if p in seen:
        return
    if p in visiting:
        return  # cycle
    visiting.add(p)
    pkg = pkgof.get(p, '')
    for d in extends.get(p, []):
        q = decl.get(d)
        if q is None and pkg:
            q = decl.get(pkg + '.' + d)
        if q:
            visit(q)
    visiting.discard(p)
    seen.add(p)
    order.append(p)


for p in sorted(files):
    visit(p)

open('files_sorted.txt', 'w').write('\n'.join(order) + '\n')
print(len(order), 'files ordered')
# report any base class not found in project (flash or missing)
missing = set()
for p, deps in extends.items():
    for d in deps:
        if d not in decl and not d.startswith('flash.') and d not in (
                'Object', 'Sprite', 'MovieClip', 'EventDispatcher', 'Array', 'Number', 'Function'):
            missing.add(d)
print('external/unresolved bases:', sorted(missing)[:20])
