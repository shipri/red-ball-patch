"""Make game/src/EditorBlocks.as from the CreateBody calls in the levels.

The editor has to offer every block the game has, with the shape and the
physics the game gives it, so the table is read out of the levels themselves
rather than written by hand: each `CreateBody("name","Type",density,friction,
restitution,verts)` becomes one entry, with the vertices exactly as the level
passes them.

usage: python3 tools/editor_blocks.py
"""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LEVELS = os.path.join(ROOT, 'game', 'src', 'Levels')
OUT = os.path.join(ROOT, 'game', 'src', 'EditorBlocks.as')


def calls(text):
    """Yield the argument list of every CreateBody(...) in text."""
    for m in re.finditer(r'CreateBody\s*\(', text):
        i = m.end()
        depth = 1
        start = i
        while i < len(text) and depth:
            c = text[i]
            if c == '(':
                depth += 1
            elif c == ')':
                depth -= 1
            i += 1
        body = text[start:i - 1]
        args, depth, cur = [], 0, ''
        for c in body:
            if c in '([':
                depth += 1
            elif c in ')]':
                depth -= 1
            if c == ',' and depth == 0:
                args.append(cur.strip())
                cur = ''
            else:
                cur += c
        args.append(cur.strip())
        if len(args) >= 5:
            yield args


def split_top(text):
    """The top level elements of an array literal, as text."""
    text = text.strip()
    if not text.startswith('['):
        return []
    inner = text[1:text.rindex(']')]
    out, depth, cur = [], 0, ''
    for c in inner:
        if c in '([':
            depth += 1
        elif c in ')]':
            depth -= 1
        if c == ',' and depth == 0:
            out.append(cur.strip())
            cur = ''
        else:
            cur += c
    if cur.strip():
        out.append(cur.strip())
    return out


# The levels pass Level's constants for the physics; they are read out of
# Level.as rather than referenced, so the table stands on its own.
CONSTANTS = {
    'defaultDensity': '1',
    'defaultFriction': '1',
    'defaultRestitution': '0.2',
}


def as3_number(text):
    text = text.strip()
    if text in CONSTANTS:
        return CONSTANTS[text]
    for name, value in sorted(CONSTANTS.items(), key=lambda kv: -len(kv[0])):
        text = re.sub(r'\b%s\b' % name, value, text)
    if re.fullmatch(r'[-\d\s.+*/()]+', text):
        value = eval(text, {'__builtins__': {}})  # arithmetic on literals only
        value = round(float(value), 6)
        return ('%d' % value) if value == int(value) else ('%g' % value)
    if re.fullmatch(r'-?\d+', text):
        return text
    if re.fullmatch(r'-?\d*\.\d+', text):
        return text
    raise SystemExit('unknown value in a CreateBody call: %r' % text)


def main():
    entries = []
    skipped = []
    for name in sorted(os.listdir(LEVELS)):
        m = re.fullmatch(r'Level_(\d+)\.as', name)
        if not m:
            continue
        level = int(m.group(1))
        text = open(os.path.join(LEVELS, name), encoding='utf-8', errors='replace').read()
        for args in calls(text):
            art, kind = args[0].strip(), args[1].strip()
            if not re.fullmatch(r'"[^"]*"', kind):
                skipped.append((level, art))
                continue
            if not re.fullmatch(r'"[^"]*"', art):
                # a name built at run time ("box" + i): the level has box0,
                # box1, ... and they share this shape and physics, so one
                # entry with a trailing * stands for all of them
                m = re.match(r'"([^"]*)"', art)
                if m is None:
                    skipped.append((level, art))
                    continue
                art = '"%s*"' % m.group(1)
            art = art.strip('"')
            kind = kind.strip('"')
            density, friction, restitution = (x.strip() for x in args[2:5])
            verts = args[5] if len(args) > 5 else 'null'
            polys = split_top(verts)
            if kind == 'Circle':
                shape = 'Circle'
                shape_args = verts
            else:
                shape = 'Polygon'
                shape_args = '[' + ','.join(polys) + ']'
            if any(e['level'] == level and e['name'] == art for e in entries):
                continue
            entries.append(dict(level=level, name=art, kind=shape,
                                density=density, friction=friction,
                                restitution=restitution, verts=shape_args))

    lines = []
    lines.append('package')
    lines.append('{')
    lines.append('   /**')
    lines.append('    * Every block of every level, with the shape and the physics that level')
    lines.append('    * gives it -- generated from the levels\' own CreateBody calls by')
    lines.append('    * tools/editor_blocks.py.  Do not edit by hand.')
    lines.append('    */')
    lines.append('   public class EditorBlocks')
    lines.append('   {')
    lines.append('      public static const ALL:Array = [')
    body = []
    for e in entries:
        body.append('         {"l":%d,"n":"%s","t":"%s","d":%s,"f":%s,"r":%s,"v":%s}'
                    % (e['level'], e['name'], e['kind'],
                       as3_number(e['density']), as3_number(e['friction']),
                       as3_number(e['restitution']), e['verts']))
    lines.append(',\n'.join(body))
    lines.append('      ];')
    lines.append('   }')
    lines.append('}')
    lines.append('')
    open(OUT, 'w').write('\n'.join(lines))
    print('%d blocks from %d levels -> %s (%d bytes)'
          % (len(entries), len({e['level'] for e in entries}), OUT, os.path.getsize(OUT)))
    if skipped:
        print('left out: %s' % ', '.join(sorted({s[1] for s in skipped})))


if __name__ == '__main__':
    main()
