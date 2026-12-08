"""Write an ABC that is `src` minus the class traits of one source file.

Used to make the `-import` library for compiling that file on its own: every
other file's classes stay available for symbol resolution, while the file's
own classes are absent, so ascending them again is not a duplicate definition.
Only the script's trait list changes; the classes' own definitions stay
(unused) so no index has to be renumbered.

usage: filter_traits.py <abc in> <abc out> <file> --order order.txt
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import abclib
from srcmap import class_files

OP_NEWCLASS = 0x58
OP_INIT_PROPERTY = 0x68


def key_of(a, mn_index):
    mn = a.multinames[mn_index]
    if mn[0] in (0x07, 0x0D):
        _k, ns_name = a.namespaces[mn[1]]
        return (a.strings[ns_name], a.strings[mn[2]])
    if mn[0] in (0x09, 0x0E):
        return ('<set>', a.strings[mn[1]])
    return (None, None)


def main():
    src, out, skip = sys.argv[1], sys.argv[2], sys.argv[3]
    order_path = sys.argv[sys.argv.index('--order') + 1]
    base = os.path.dirname(os.path.abspath(order_path))
    order = [os.path.join(base, l.strip()) for l in open(order_path) if l.strip()]
    a = abclib.parse(open(src, 'rb').read())
    cw = class_files(order)
    script = a.scripts[0]

    keep, drop = [], set()
    for t in script['traits']:
        key = key_of(a, a.instances[t['classi']]['name'])
        if cw.get(key) == skip:
            drop.add(t['classi'])
        else:
            keep.append(t)

    # the script init creates the classes in order; drop the blocks of the
    # ones we take out, so the init still only creates what it has traits for
    body = [b for b in a.bodies if b['method'] == script['init']][0]
    code = list(body['code'])
    prologue, epilogue = code[:2], code[-1:]
    blocks, cur = [], []
    for ins in code[2:-1]:
        cur.append(ins)
        if ins[0] == OP_INIT_PROPERTY:
            blocks.append(cur)
            cur = []
    if len(blocks) != len(script['traits']):
        raise SystemExit('blocks %d != traits %d' % (len(blocks), len(script['traits'])))
    new_code = list(prologue)
    kept = 0
    for i, block in enumerate(blocks):
        cls = None
        for op, ops in block:
            if op == OP_NEWCLASS:
                cls = ops[0]
        if cls in drop:
            continue
        new_code.extend(block)
        kept += 1
    new_code.extend(epilogue)
    body['code'] = new_code
    # slots of the remaining class traits stay as they are: they are only
    # meaningful to the program that ran the init, and this is an import.

    a.scripts = [{'init': script['init'], 'traits': keep}]
    print('%s: kept %d of %d class traits' % (skip, kept, len(blocks)))
    open(out, 'wb').write(abclib.write(a))


if __name__ == '__main__':
    main()
