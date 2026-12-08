"""Rebuild a SWF with several DoABC tags (one per compiled file), like mxmlc.

usage: build_swf2.py <template swf> <out swf> <abc1[:name1]> <abc2[:name2]> ...
Every DoABC of the template is dropped and the given ABCs take their place, in
order, at the position of the template's first one -- after FileAttributes,
the shape and PlaceObject tags, and before SymbolClass.  Other tags are kept
byte for byte, so SymbolClass / timeline linkage stays intact.

Placement matters: FileAttributes must be the first tag of a SWF, and a file
whose ABCs come before it is one a strict player may render without ever
running its ActionScript.
"""
import sys
import zlib

sys.path.insert(0, '/tmp/work')
from build_swf import read_swf, split_tags, pack_tag


def build_multi(orig_swf, abcs, out_path):
    sig, ver, body = read_swf(orig_swf)
    head, tags = split_tags(body)
    out = [head]
    slots = [i for i, (code, payload) in enumerate(tags) if code == 82]
    at = slots[0] if slots else next((i for i, (c, p) in enumerate(tags) if c == 0), len(tags))
    encoded = []
    for name, data in abcs:
        flags = 0
        if name:
            payload = b'\x00\x00\x00\x00' + name.encode() + b'\x00' + data
        else:
            payload = b'\x00\x00\x00\x00' + b'\x00' + data
        encoded.append(pack_tag(82, payload))
    for i, (code, payload) in enumerate(tags):
        if i == at:
            out.extend(encoded)
        if code == 82:
            continue
        if code == 0:
            out.append(b'\x00\x00')
            continue
        out.append(pack_tag(code, payload))
    body = b''.join(out)
    hdr = b'FWS' + bytes([ver]) + (8 + len(body)).to_bytes(4, 'little')
    data = hdr + body
    comp = b'CWS' + bytes([ver]) + (8 + len(body)).to_bytes(4, 'little') + zlib.compress(body, 9)
    open(out_path, 'wb').write(comp)
    return len(data), len(comp)


if __name__ == '__main__':
    orig, out = sys.argv[1], sys.argv[2]
    abcs = []
    for spec in sys.argv[3:]:
        if ':' in spec:
            path, name = spec.rsplit(':', 1)
        else:
            path, name = spec, spec.rsplit('/', 1)[-1]
        abcs.append((name, open(path, 'rb').read()))
    raw, comp = build_multi(orig, abcs, out)
    print('raw', raw, 'compressed', comp, '->', out, 'abcs', len(abcs))
