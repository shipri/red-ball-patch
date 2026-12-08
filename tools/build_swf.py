"""Rebuild the SWF with a freshly compiled ABC.

Keeps every tag of the original file byte for byte, except the DoABC tags
which are replaced by a single DoABC carrying our compiled code.  The
SymbolClass tags keep pointing at the same class names, so the timeline /
library linkage is untouched.
"""
import sys
import zlib


def read_swf(path):
    d = open(path, 'rb').read()
    sig = d[:3]
    ver = d[3]
    if sig == b'CWS':
        body = zlib.decompress(d[8:])
    else:
        body = d[8:]
    return sig, ver, body


def split_tags(body):
    """body: bytes after the 8 byte header. returns (header_rest, tags list)"""
    off = 0
    nb = body[off] >> 3
    rect_len = (5 + 4 * nb + 7) // 8
    head = body[:rect_len + 4]
    off = rect_len + 4
    tags = []
    while off < len(body):
        h = body[off] | (body[off + 1] << 8)
        code = h >> 6
        ln = h & 0x3f
        p = off
        off += 2
        if ln == 0x3f:
            ln = int.from_bytes(body[off:off + 4], 'little')
            off += 4
        payload = body[off:off + ln]
        off += ln
        tags.append((code, payload))
        if code == 0:
            break
    return head, tags


def pack_tag(code, payload):
    h = code << 6
    if len(payload) < 0x3f:
        h |= len(payload)
        return h.to_bytes(2, 'little') + payload
    h |= 0x3f
    return h.to_bytes(2, 'little') + len(payload).to_bytes(4, 'little') + payload


def build(orig_swf, abc_path, out_path, new_tags_before=None, extra_tags=None):
    sig, ver, body = read_swf(orig_swf)
    head, tags = split_tags(body)
    abc = open(abc_path, 'rb').read()
    doabc = b'\x00\x00\x00\x00' + b'\x00' + abc

    out = [head]
    inserted = False
    for code, payload in tags:
        if code == 82:                      # DoABC
            if not inserted:
                out.append(pack_tag(82, doabc))
                inserted = True
            continue
        if code == 0:
            out.append(b'\x00\x00')
            continue
        if extra_tags:
            for match_code, tag_bytes in extra_tags:
                if code == match_code and not getattr(build, '_x_%d' % match_code, False):
                    out.append(tag_bytes)
        out.append(pack_tag(code, payload))
    if not inserted:
        # insert before the final ShowFrame-ish tags: put right after the header
        out.insert(1, pack_tag(82, doabc))

    body = b''.join(out)
    hdr = b'FWS' + bytes([ver]) + (8 + len(body)).to_bytes(4, 'little')
    data = hdr + body
    comp = b'CWS' + bytes([ver]) + (8 + len(body)).to_bytes(4, 'little') + zlib.compress(body, 9)
    open(out_path, 'wb').write(comp)
    return len(data), len(comp)


if __name__ == '__main__':
    orig, abc, out = sys.argv[1], sys.argv[2], sys.argv[3]
    raw, comp = build(orig, abc, out)
    print('raw', raw, 'compressed', comp, '->', out)
